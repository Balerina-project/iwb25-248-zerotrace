public type Event record {
    string id;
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

public type EventCreate record {
    string title;
    string description;
    string category;
    string location;
    string dateTime;
    int maxAttendees;
};
