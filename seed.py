from extensions import db
from models import Course, User

def init_database():
    db.create_all()

    if Course.query.count() == 0:
        courses = [
            Course(course_name="Python Programming", course_code="PY101", course_duration=6),
            Course(course_name="Web Development", course_code="WD201", course_duration=8),
            Course(course_name="Data Science", course_code="DS301", course_duration=12),
        ]
        db.session.add_all(courses)

    if not User.query.filter_by(username="admin").first():
        admin = User(username="admin", role="admin")
        admin.set_password("admin123")
        db.session.add(admin)

