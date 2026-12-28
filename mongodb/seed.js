const fs = require("fs");

const database = db.getSiblingDB("database_internals_lab");

const record = JSON.parse(
    fs.readFileSync("data/users.json", "utf8")
);

if (!database.getCollectionNames().includes("users")) {
    throw new Error("The users collection has not been created.");
}

const result = database.users.insertOne({
    _id: Int32(record.id),
    name: record.name,
    email: record.email,
    password: record.password,
    created_at: new Date(record.created_at),
    updated_at: new Date(record.updated_at)
});

printjson(result);