from extensions import db
import uuid
from datetime import datetime
from werkzeug.security import generate_password_hash, check_password_hash

class Course(db.Model):
    __tablename__ = "courses"
    course_id = db.Column(db.String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    course_name = db.Column(db.String(255), nullable=False)
    course_code = db.Column(db.String(20), unique=True, nullable=False)
    course_duration = db.Column(db.Integer, nullable=False)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)

    students = db.relationship("Student", backref="course", lazy=True)

    def to_dict(self):
        return {
            "course_id": self.course_id,
            "course_name": self.course_name,
            "course_code": self.course_code,
            "course_duration": self.course_duration,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }

class Student(db.Model):
    __tablename__ = "students"
    student_id = db.Column(db.String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    name = db.Column(db.String(255), nullable=False)
    email = db.Column(db.String(255), unique=True, nullable=False)
    phone = db.Column(db.String(20))
    enrollment_date = db.Column(db.DateTime, default=datetime.utcnow)
    course_id = db.Column(db.String(36), db.ForeignKey("courses.course_id"), nullable=True)

    def to_dict(self):
        return {
            "student_id": self.student_id,
            "name": self.name,
            "email": self.email,
            "phone": self.phone,
            "enrollment_date": self.enrollment_date.isoformat() if self.enrollment_date else None,
            "course_id": self.course_id,
            "course": self.course.to_dict() if self.course else None,
        }

class User(db.Model):
    __tablename__ = "users"
    user_id = db.Column(db.String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    username = db.Column(db.String(80), unique=True, nullable=False)
    password_hash = db.Column(db.String(255), nullable=False)
    role = db.Column(db.String(20), nullable=False, default="student")
    student_id = db.Column(db.String(36), db.ForeignKey("students.student_id"), nullable=True)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)

    def set_password(self, password):
        self.password_hash = generate_password_hash(password)

    def check_password(self, password):
        return check_password_hash(self.password_hash, password)
