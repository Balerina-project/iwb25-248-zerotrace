public type User record {
    string id;
    string name;
    string email;
    string password;
    string role;
    string createdAt;
    boolean isActive;
};

public type UserRegistration record {
    string name;
    string email;
    string password;
};

public type LoginRequest record {
    string email;
    string password;
};
