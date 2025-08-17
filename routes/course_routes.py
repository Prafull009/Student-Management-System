from flask import Blueprint, request, jsonify
from extensions import db, logger
from models import Course
from utils.decorators import admin_required, login_required

course_bp = Blueprint("courses", __name__)

@course_bp.route("", methods=["POST"])
@admin_required
def create_course():
    try:
        data = request.get_json()
        course_name = data.get("course_name")
        course_code = data.get("course_code")
        course_duration = data.get("course_duration")

        if not all([course_name, course_code, course_duration]):
            return jsonify({"error": "All course fields are required"}), 400

        if Course.query.filter_by(course_code=course_code).first():
            return jsonify({"error": "Course code already exists"}), 400

        course = Course(course_name=course_name, course_code=course_code, course_duration=int(course_duration))
        db.session.add(course)
        db.session.commit()

        return jsonify({"message": "Course created successfully", "course": course.to_dict()}), 201
    except Exception as e:
        db.session.rollback()
        logger.error(f"Course creation error: {str(e)}")
        return jsonify({"error": "Failed to create course"}), 500

@course_bp.route("", methods=["GET"])
@login_required
def get_courses():
    try:
        courses = Course.query.all()
        return jsonify({"courses": [course.to_dict() for course in courses]}), 200
    except Exception as e:
        logger.error(f"Get courses error: {str(e)}")
        return jsonify({"error": "Failed to retrieve courses"}), 500

@course_bp.route("/<course_id>", methods=["GET"])
@login_required
def get_course(course_id):
    try:
        course = Course.query.get_or_404(course_id)
        return jsonify({"course": course.to_dict()}), 200
    except Exception as e:
        logger.error(f"Get course error: {str(e)}")
        return jsonify({"error": "Course not found"}), 404
