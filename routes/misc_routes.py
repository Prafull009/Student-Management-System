from flask import Blueprint, jsonify, session
from models import Student, Course
from utils.decorators import login_required

misc_bp = Blueprint("misc", __name__)

@misc_bp.route("dashboard", methods=["GET"])
@login_required
def dashboard():
    try:
        if session["role"] == "admin":
            total_students = Student.query.count()
            total_courses = Course.query.count()
            enrolled_students = Student.query.filter(Student.course_id.isnot(None)).count()

            return jsonify({
                "role": "admin",
                "statistics": {
                    "total_students": total_students,
                    "total_courses": total_courses,
                    "enrolled_students": enrolled_students,
                    "unenrolled_students": total_students - enrolled_students
                }
            }), 200
        else:
            student = Student.query.get(session.get("student_id"))
            return jsonify({"role": "student", "student": student.to_dict() if student else None}), 200
    except Exception:
        return jsonify({"error": "Failed to load dashboard"}), 500

@misc_bp.route("health", methods=["GET"])
def health_check():
    return jsonify({"status": "healthy", "message": "Student Course Management System is running"}), 200
