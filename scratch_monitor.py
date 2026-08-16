import subprocess
import time
import json
from collections import defaultdict

duration = 60 # seconds
interval = 2 # seconds

metrics = defaultdict(lambda: {'cpu': [], 'mem': []})

print(f"Monitoring docker stats for {duration} seconds...")
start_time = time.time()

def parse_mem(mem_str):
    # e.g., "12.5MiB" or "1.2GiB"
    mem_str = mem_str.split(' / ')[0].strip()
    if 'MiB' in mem_str:
        return float(mem_str.replace('MiB', ''))
    elif 'GiB' in mem_str:
        return float(mem_str.replace('GiB', '')) * 1024
    elif 'KiB' in mem_str:
        return float(mem_str.replace('KiB', '')) / 1024
    elif 'B' in mem_str:
        return float(mem_str.replace('B', '')) / (1024 * 1024)
    return 0.0

while time.time() - start_time < duration:
    result = subprocess.run(['docker', 'stats', '--no-stream', '--format', '{"name": "{{.Name}}", "cpu": "{{.CPUPerc}}", "mem": "{{.MemUsage}}"}'], capture_output=True, text=True)
    
    for line in result.stdout.strip().split('\n'):
        if not line:
            continue
        try:
            data = json.loads(line)
            name = data['name']
            cpu = float(data['cpu'].replace('%', ''))
            mem = parse_mem(data['mem'])
            
            metrics[name]['cpu'].append(cpu)
            metrics[name]['mem'].append(mem)
        except Exception as e:
            pass
            
    time.sleep(interval)

print("\n--- Monitoring Complete ---\n")
for name, data in metrics.items():
    if not data['cpu']:
        continue
    avg_cpu = sum(data['cpu']) / len(data['cpu'])
    max_cpu = max(data['cpu'])
    avg_mem = sum(data['mem']) / len(data['mem'])
    max_mem = max(data['mem'])
    
    print(f"Container: {name}")
    print(f"  CPU: Peak: {max_cpu:.2f}% / Average: {avg_cpu:.2f}%")
    print(f"  RAM: Peak: {max_mem:.2f} MiB / Average: {avg_mem:.2f} MiB")
    print()
