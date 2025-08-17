# Student Management System (Flask)

A simple **Flask-based Student & Course Management System** with authentication, role-based access (Admin/Faculty/Student), and RESTful APIs for managing students and courses.

---

## Features

* User authentication (`register`, `login`, `logout`)
* Role-based access control (Admin, Faculty, Student)
* CRUD operations for students
* Bulk add students
* Manage courses
* Dashboard statistics (students & courses count)
* Health check endpoint

---

## Tech Stack

* **Backend:** Flask, SQLAlchemy
* **Database:** SQLite (default, can be changed to MySQL/Postgres)
* **Auth:** Flask-Login + Session-based

---

## Project Structure

```
project/
│── app.py                 # Main entry point
│── models.py              # Database models
│── routes/
│   ├── auth.py            # Register, login, logout
│   ├── students.py        # Student CRUD & bulk add
│   ├── courses.py         # Course management
│   ├── dashboard.py       # Dashboard stats
│   └── health.py          # Health check
│── requirements.txt       # Dependencies
│── README.md              # Documentation
```

---

## Setup Instructions

### 1. Clone the repo

```bash
git clone https://github.com/your-username/student-management.git
cd student-management
```

### 2. Create virtual environment

```bash
python -m venv venv
source venv/bin/activate   # Mac/Linux
venv\Scripts\activate      # Windows
```

### 3. Install dependencies

```bash
pip install -r requirements.txt
```

### 4. Run database migrations

```bash
python
>>> from app import db
>>> db.create_all()
>>> exit()
```

### 5. Start the server

```bash
python app.py
```

Server will run at **[http://127.0.0.1:5000](http://127.0.0.1:5000)**

---

## API Endpoints

### Auth

| Method | Endpoint    | Description   | Input                    |
| ------ | ----------- | ------------- | ------------------------ |
| POST   | `/register` | Register user | username, password, role |
| POST   | `/login`    | Login user    | username, password       |
| POST   | `/logout`   | Logout user   | –                        |

### Students

| Method | Endpoint             | Description       | Input                          |
| ------ | -------------------- | ----------------- | ------------------------------ |
| POST   | `/students`          | Add student       | name, email, phone, course\_id |
| GET    | `/students`          | List students     | –                              |
| PUT    | `/students/<id>`     | Update student    | name, email, phone, course\_id |
| DELETE | `/students/<id>`     | Delete student    | –                              |
| POST   | `/students/bulk_add` | Bulk add students | list of students               |

### Courses

| Method | Endpoint   | Description  | Input                      |
| ------ | ---------- | ------------ | -------------------------- |
| POST   | `/courses` | Add course   | course\_name, course\_code |
| GET    | `/courses` | List courses | –                          |

### Dashboard & Health

| Method | Endpoint     | Description   | Input |
| ------ | ------------ | ------------- | ----- |
| GET    | `/dashboard` | Summary stats | –     |
| GET    | `/health`    | Health check  | –     |

---

## Example Requests (Postman)

### Register

```json
POST /register
{
  "username": "john_doe",
  "password": "securePass123",
  "role": "faculty"
}
```

### Add Student

```json
POST /students
{
  "name": "Alice Johnson",
  "email": "alice@example.com",
  "phone": "9876543210",
  "course_id": 1
}
```

### Add Course

```json
POST /courses
{
  "course_name": "Computer Science",
  "course_code": "CS101"
}
```

### Bulk Add Students

```json
POST /students/bulk_add
{
  "students": [
    {
      "name": "Bob Smith",
      "email": "bob@example.com",
      "phone": "1234567890",
      "course_id": 1
    },
    {
      "name": "Clara White",
      "email": "clara@example.com",
      "phone": "9876543210",
      "course_id": 2
    }
  ]
}
```

---

## Testing with Postman

* Set **Content-Type = application/json** in headers.
* Login to get a session before accessing protected routes (`/students`, `/courses`, `/dashboard`).
* Use **Bulk Add** for adding multiple students at once.
