from flask import Blueprint, request, jsonify, session
from extensions import db, logger
from models import Student, Course, User
from utils.decorators import login_required, admin_required

student_bp = Blueprint("students", __name__)

@student_bp.route("", methods=["POST"])
@admin_required
def create_student():
    try:
        data = request.get_json()
        name = data.get("name")
        email = data.get("email")
        phone = data.get("phone")
        course_id = data.get("course_id")

        if not all([name, email]):
            return jsonify({"error": "Name and email are required"}), 400

        if course_id and not Course.query.get(course_id):
            return jsonify({"error": "Course not found"}), 400

        if Student.query.filter_by(email=email).first():
            return jsonify({"error": "Email already exists"}), 400

        student = Student(name=name, email=email, phone=phone, course_id=course_id)
        db.session.add(student)
        db.session.commit()

        return jsonify({"message": "Student created successfully", "student": student.to_dict()}), 201
    except Exception as e:
        db.session.rollback()
        logger.error(f"Student creation error: {str(e)}")
        return jsonify({"error": "Failed to create student"}), 500

@student_bp.route("", methods=["GET"])
@login_required
def get_students():
    try:
        if session["role"] == "admin":
            students = Student.query.all()
        else:
            students = Student.query.filter_by(student_id=session.get("student_id")).all()
        return jsonify({"students": [s.to_dict() for s in students]}), 200
    except Exception as e:
        logger.error(f"Get students error: {str(e)}")
        return jsonify({"error": "Failed to retrieve students"}), 500

@student_bp.route("/<student_id>", methods=["GET"])
@login_required
def get_student(student_id):
    try:
        if session["role"] == "student" and session.get("student_id") != student_id:
            return jsonify({"error": "Access denied"}), 403
        student = Student.query.get_or_404(student_id)
        return jsonify({"student": student.to_dict()}), 200
    except Exception as e:
        logger.error(f"Get student error: {str(e)}")
        return jsonify({"error": "Student not found"}), 404

@student_bp.route("/<student_id>", methods=["PUT"])
@admin_required
def update_student(student_id):
    try:
        student = Student.query.get_or_404(student_id)
        data = request.get_json()

        if "course_id" in data and data["course_id"] != student.course_id:
            if data["course_id"] and not Course.query.get(data["course_id"]):
                return jsonify({"error": "Course not found"}), 400

        if "email" in data and data["email"] != student.email:
            if Student.query.filter_by(email=data["email"]).first():
                return jsonify({"error": "Email already exists"}), 400

        student.name = data.get("name", student.name)
        student.email = data.get("email", student.email)
        student.phone = data.get("phone", student.phone)
        student.course_id = data.get("course_id", student.course_id)

        db.session.commit()
        return jsonify({"message": "Student updated successfully", "student": student.to_dict()}), 200
    except Exception as e:
        db.session.rollback()
        logger.error(f"Student update error: {str(e)}")
        return jsonify({"error": "Failed to update student"}), 500

@student_bp.route("/<student_id>", methods=["DELETE"])
@admin_required
def delete_student(student_id):
    try:
        student = Student.query.get_or_404(student_id)
        restrict_if_enrolled = request.args.get("restrict_if_enrolled", "false").lower() == "true"

        if restrict_if_enrolled and student.course_id:
            return jsonify({"error": "Cannot delete student who is enrolled in a course", "student": student.to_dict()}), 400

        user = User.query.filter_by(student_id=student_id).first()
        if user:
            db.session.delete(user)

        db.session.delete(student)
        db.session.commit()
        return jsonify({"message": "Student deleted successfully"}), 200
    except Exception as e:
        db.session.rollback()
        logger.error(f"Student deletion error: {str(e)}")
        return jsonify({"error": "Failed to delete student"}), 500

@student_bp.route("/bulk-operations", methods=["POST"])
@admin_required
def bulk_student_operations():
    try:
        data = request.get_json()
        operation = data.get("operation")
        students_data = data.get("students", [])

        if operation not in ["create", "update", "delete"]:
            return jsonify({"error": "Invalid operation"}), 400

        results = []
        for sd in students_data:
            try:
                if operation == "create":
                    if sd.get("course_id") and not Course.query.get(sd["course_id"]):
                        raise ValueError("Course not found")
                    student = Student(name=sd["name"], email=sd["email"], phone=sd.get("phone"), course_id=sd.get("course_id"))
                    db.session.add(student)
                    results.append({"status": "created", "email": sd["email"]})

                elif operation == "update":
                    student = Student.query.get(sd["student_id"])
                    if student:
                        student.name = sd.get("name", student.name)
                        student.email = sd.get("email", student.email)
                        student.phone = sd.get("phone", student.phone)
                        student.course_id = sd.get("course_id", student.course_id)
                        results.append({"status": "updated", "student_id": student.student_id})

                elif operation == "delete":
                    student = Student.query.get(sd["student_id"])
                    if student:
                        db.session.delete(student)
                        results.append({"status": "deleted", "student_id": student.student_id})

            except Exception as e:
                results.append({"status": "error", "error": str(e), "data": sd})

        db.session.commit()
        return jsonify({"message": "Bulk operation completed", "results": results}), 200
    except Exception as e:
        db.session.rollback()
        logger.error(f"Bulk operation error: {str(e)}")
        return jsonify({"error": "Bulk operation failed"}), 500
