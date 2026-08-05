from locust import HttpUser, task, between

class CloudCartographerUser(HttpUser):
    wait_time = between(1, 5)

    @task(3)
    def view_status(self):
        self.client.get("/status")

    @task(1)
    def view_root(self):
        self.client.get("/")
