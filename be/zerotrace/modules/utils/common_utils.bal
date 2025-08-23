import ballerina/time;

// Generate unique ID
public function generateId() returns string {
    return "id_" + time:utcNow()[0].toString() + "_" + (time:utcNow()[1] / 1000000).toString();
}

// Get current timestamp
public function getCurrentTimestamp() returns string {
    return time:utcToString(time:utcNow());
}

// Validate email format
public function isValidEmail(string email) returns boolean {
    return email.includes("@") && email.includes(".");
}
