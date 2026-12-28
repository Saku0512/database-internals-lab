const database = db.getSiblingDB("database_internals_lab");

database.createCollection("users", {
    validator: {
        $jsonSchema: {
            bsonType: "object",
            required: [
                "_id",
                "name",
                "email",
                "password",
                "created_at",
                "updated_at"
            ],
            additionalProperties: false,
            properties: {
                _id: {
                    bsonType: "int"
                },
                name: {
                    bsonType: "string",
                    maxLength: 256
                },
                email: {
                    bsonType: "string",
                    maxLength: 256
                },
                password: {
                    bsonType: "string",
                    maxLength: 256
                },
                created_at: {
                    bsonType: "date"
                },
                updated_at: {
                    bsonType: "date"
                }
            }
        }
    },
    validationLevel: "strict",
    validationAction: "error"
});