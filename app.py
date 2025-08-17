from flask import Flask
from extensions import db, logger
from config import Config
from routes import register_blueprints
from seed import init_database

def create_app():
    app = Flask(__name__)
    app.config.from_object(Config)

    db.init_app(app)

    register_blueprints(app)

    with app.app_context():
        init_database()

    return app

if __name__ == "__main__":
    app = create_app()
    app.run(debug=True, host="0.0.0.0", port=5000)
