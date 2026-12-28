CREATE DATABASE database_internals_lab
    CHARACTER SET utf8mb4;

USE database_internals_lab;

SET time_zone = '+00:00';

CREATE TABLE users (
    id INT NOT NULL PRIMARY KEY,
    name VARCHAR(256) NOT NULL,
    email VARCHAR(256) NOT NULL,
    password VARCHAR(256) NOT NULL,
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL
) ENGINE=InnoDB;