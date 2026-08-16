from locust import HttpUser, task, between

class SampleAppUser(HttpUser):
    # This simulates a user waiting between 1 and 3 seconds between actions
    wait_time = between(1, 3)
    
    # Store the user token if you plan on testing authenticated routes
    token = None

    @task(3)
    def ping_api(self):
        # Hits the unauthenticated ping endpoint
        self.client.get("/api/ping")

    @task(1)
    def load_frontend(self):
        # Simulates a user visiting the frontend on port 3000 (if locust runs against frontend url)
        # Note: If locust runs against the backend directly (port 8080), this may 404
        self.client.get("/")

    @task(1)
    def register_and_login(self):
        import random
        import string
        
        # Generate random user details
        rand_str = ''.join(random.choices(string.ascii_lowercase + string.digits, k=8))
        email = f"user_{rand_str}@example.com"
        password = "password123"
        
        # Register (Writes to DB, hashes password)
        self.client.post("/api/register", json={
            "email": email, 
            "password": password, 
            "name": f"User {rand_str}"
        })
        
        # Login (Queries DB, verifies password hash)
        self.client.post("/api/login", json={
            "email": email, 
            "password": password
        })
