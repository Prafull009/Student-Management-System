from .auth_routes import auth_bp
from .course_routes import course_bp
from .student_routes import student_bp
from .misc_routes import misc_bp

def register_blueprints(app):
    app.register_blueprint(auth_bp, url_prefix="/auth")
    app.register_blueprint(course_bp, url_prefix="/courses")
    app.register_blueprint(student_bp, url_prefix="/students")
    app.register_blueprint(misc_bp, url_prefix="/")
