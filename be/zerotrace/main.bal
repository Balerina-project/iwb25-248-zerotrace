import ballerina/crypto;
import ballerina/http;
import ballerina/jwt;
import ballerina/log;
import ballerina/mongodb;
import ballerina/time;

// Configurations
configurable int PORT = 8080;
configurable string MONGO_URI = "mongodb+srv://zerotrace0trz:hBViKMvua2ZsqpSP@cluster0.eqp7amu.mongodb.net/?retryWrites=true&w=majority&appName=Cluster0";
configurable string JWT_SECRET = "zerotrace-local-secret-2025";

// Data Types
type User record {
    string _id;
    string name;
    string email;
    string password;
    string role;
    string createdAt;
    boolean isActive;
};

type UserRegistration record {
    string name;
    string email;
    string password;
};

type LoginRequest record {
    string email;
    string password;
};

type Event record {
    string _id;
    string title;
    string description;
    string category;
    string location;
    string dateTime;
    int maxAttendees;
    int currentAttendees;
    string createdBy;
    string createdAt;
    boolean isActive;
};

type EventCreate record {
    string title;
    string description;
    string category;
    string location;
    string dateTime;
    int maxAttendees;
};

// MongoDB client (Atlas)
mongodb:Client mongoClient = check new (MONGO_URI, "eventhub_db");

// Utility Functions
function generateId() returns string {
    return "id_" + time:utcNow()[0].toString() + "_" + (time:utcNow()[1] / 1000000).toString();
}

function getCurrentTimestamp() returns string {
    return time:utcToString(time:utcNow());
}

function hashPassword(string password) returns string {
    byte[] hashedBytes = crypto:hashSha256(password.toBytes());
    return hashedBytes.toBase64();
}

function verifyPassword(string password, string hashedPassword) returns boolean {
    string newHash = hashPassword(password);
    return newHash == hashedPassword;
}

function generateJWT(User user) returns string {
    jwt:IssuerConfig issuerConfig = {
        username: user.email,
        issuer: "zerotrace",
        audience: ["eventhub"],
        customClaims: {
            "userId": user._id,
            "role": user.role,
            "name": user.name
        },
        expTime: 3600
    };
    string|jwt:Error token = jwt:issue(issuerConfig);
    if (token is jwt:Error) {
        return "invalid_token";
    }
    return token;
}

function verifyJWT(string authHeader) returns User|error {
    if (!authHeader.startsWith("Bearer ")) {
        return error("Invalid authorization format");
    }
    string token = authHeader.substring(7);
    jwt:Payload|jwt:Error payload = jwt:validate(token, {
                                                            issuer: "zerotrace",
                                                            audience: "eventhub"
                                                        });
    if (payload is jwt:Error) {
        return error("Invalid token");
    }
    string? userId = payload.customClaims["userId"].toString();
    if (userId is ()) {
        return error("Invalid token payload");
    }
    User|error user = getUserById(userId);
    return user;
}

// Database Functions (CRUD)
function createUser(User user) returns error? {
    check mongoClient->insertOne("users", user);
}

function getUserByEmail(string email) returns User|error {
    json|error result = mongoClient->findOne("users", {"email": email, "isActive": true});
    if (result is error || result is ()) {
        return error("User not found");
    }
    return <User>result;
}

function getUserById(string userId) returns User|error {
    json|error result = mongoClient->findOne("users", {"_id": userId, "isActive": true});
    if (result is error || result is ()) {
        return error("User not found");
    }
    return <User>result;
}

function createEvent(Event event) returns error? {
    check mongoClient->insertOne("events", event);
}

function getEvents(int page = 1, int size = 10) returns Event[]|error {
    int skip = (page - 1) * size;
    json[]|error result = mongoClient->find("events", {"isActive": true}, skip, size);
    if (result is error) {
        return result;
    }
    Event[] events = [];
    foreach var evt in result {
        events.push(<Event>evt);
    }
    return events;
}

function getEventById(string eventId) returns Event|error {
    json|error result = mongoClient->findOne("events", {"_id": eventId, "isActive": true});
    if (result is error || result is ()) {
        return error("Event not found");
    }
    return <Event>result;
}

// HTTP Listener
http:CorsConfig corsConfig = {
    allowOrigins: ["http://localhost:3000", "http://localhost:3001"],
    allowCredentials: true,
    allowHeaders: ["*"],
    allowMethods: ["GET", "POST", "PUT", "DELETE", "OPTIONS"]
};
listener http:Listener httpListener = new (PORT, {
    cors: corsConfig
});

// Root endpoint
service / on httpListener {
    resource function get .() returns json {
        return {
            "project": "EventHub ZeroTrace Backend",
            "version": "0.1.0",
            "author": "dulshanMMS",
            "started": getCurrentTimestamp(),
            "status": "running",
            "endpoints": {
                "auth": "/api/auth",
                "events": "/api/events",
                "dashboard": "/api/dashboard",
                "admin": "/api/admin",
                "health": "/health"
            }
        };
    }
}

// Health Check Service
service /health on httpListener {
    resource function get .() returns json|http:InternalServerError {
        var result = mongoClient->findOne("users", {});
        if (result is error) {
            return <http:InternalServerError>{
                body: {
                    "status": "DOWN",
                    "database": "disconnected",
                    "timestamp": getCurrentTimestamp(),
                    "error": result.message()
                }
            };
        }
        return {
            "status": "UP",
            "database": "connected",
            "timestamp": getCurrentTimestamp(),
            "version": "0.1.0",
            "author": "dulshanMMS"
        };
    }
}

// Authentication Service
service /api/auth on httpListener {
    // POST /api/auth/register
    resource function post register(UserRegistration userReg) returns json|http:BadRequest|http:Conflict {
        User|error existingUser = getUserByEmail(userReg.email);
        if (existingUser is User) {
            return <http:Conflict>{
                body: {
                    "success": false,
                    "message": "User already exists with this email",
                    "timestamp": getCurrentTimestamp()
                }
            };
        }
        User newUser = {
            _id: generateId(),
            name: userReg.name,
            email: userReg.email,
            password: hashPassword(userReg.password),
            role: "user",
            createdAt: getCurrentTimestamp(),
            isActive: true
        };
        error? result = createUser(newUser);
        if (result is error) {
            return <http:BadRequest>{
                body: {
                    "success": false,
                    "message": "Failed to create user",
                    "timestamp": getCurrentTimestamp()
                }
            };
        }
        return {
            "success": true,
            "message": "User registered successfully",
            "data": {
                "id": newUser._id,
                "name": newUser.name,
                "email": newUser.email,
                "role": newUser.role
            },
            "timestamp": getCurrentTimestamp()
        };
    }

    // POST /api/auth/login
    resource function post login(LoginRequest loginReq) returns json|http:Unauthorized {
        User|error user = getUserByEmail(loginReq.email);
        if (user is error) {
            return <http:Unauthorized>{
                body: {
                    "success": false,
                    "message": "Invalid email or password",
                    "timestamp": getCurrentTimestamp()
                }
            };
        }
        if (!verifyPassword(loginReq.password, user.password)) {
            return <http:Unauthorized>{
                body: {
                    "success": false,
                    "message": "Invalid email or password",
                    "timestamp": getCurrentTimestamp()
                }
            };
        }
        string token = generateJWT(user);
        return {
            "success": true,
            "message": "Login successful",
            "data": {
                "user": {
                    "id": user._id,
                    "name": user.name,
                    "email": user.email,
                    "role": user.role
                },
                "token": token
            },
            "timestamp": getCurrentTimestamp()
        };
    }

    // GET /api/auth/me
    resource function get me(@http:Header string? authorization) returns json|http:Unauthorized {
        if (authorization is ()) {
            return <http:Unauthorized>{body: {"success": false, "message": "Authorization header missing"}};
        }
        User|error user = verifyJWT(authorization);
        if (user is error) {
            return <http:Unauthorized>{body: {"success": false, "message": "Invalid token"}};
        }
        return {
            "success": true,
            "data": {
                "id": user._id,
                "name": user.name,
                "email": user.email,
                "role": user.role
            },
            "timestamp": getCurrentTimestamp()
        };
    }
}

// Events Service
service /api/events on httpListener {
    // GET /api/events
    resource function get .(int page = 1, int size = 10) returns json {
        Event[]|error events = getEvents(page, size);
        if (events is error) {
            return {
                "success": false,
                "message": "Failed to fetch events",
                "timestamp": getCurrentTimestamp()
            };
        }
        return {
            "success": true,
            "data": {
                "events": events,
                "pagination": {
                    "page": page,
                    "size": size,
                    "totalElements": events.length()
                }
            },
            "timestamp": getCurrentTimestamp()
        };
    }

    // GET /api/events/{id}
    resource function get [string id]() returns json|http:NotFound {
        Event|error event = getEventById(id);
        if (event is error) {
            return <http:NotFound>{
                body: {
                    "success": false,
                    "message": "Event not found",
                    "timestamp": getCurrentTimestamp()
                }
            };
        }
        return {
            "success": true,
            "data": event,
            "timestamp": getCurrentTimestamp()
        };
    }

    // POST /api/events
    resource function post .(@http:Header string? authorization, EventCreate eventData)
                            returns json|http:Unauthorized|http:BadRequest {
        if (authorization is ()) {
            return <http:Unauthorized>{body: {"success": false, "message": "Authorization required"}};
        }
        User|error user = verifyJWT(authorization);
        if (user is error) {
            return <http:Unauthorized>{body: {"success": false, "message": "Invalid token"}};
        }
        Event newEvent = {
            _id: generateId(),
            title: eventData.title,
            description: eventData.description,
            category: eventData.category,
            location: eventData.location,
            dateTime: eventData.dateTime,
            maxAttendees: eventData.maxAttendees,
            currentAttendees: 0,
            createdBy: user._id,
            createdAt: getCurrentTimestamp(),
            isActive: true
        };
        error? result = createEvent(newEvent);
        if (result is error) {
            return <http:BadRequest>{
                body: {
                    "success": false,
                    "message": "Failed to create event",
                    "timestamp": getCurrentTimestamp()
                }
            };
        }
        return {
            "success": true,
            "message": "Event created successfully",
            "data": newEvent,
            "timestamp": getCurrentTimestamp()
        };
    }
}
