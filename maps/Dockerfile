FROM python:3.12-slim
RUN apt-get update && apt-get install -y --no-install-recommends fonts-dejavu-core curl osmium-tool ca-certificates && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY server.py import_osm.py build_graph.py regions.json prepare.sh ./
COPY tests ./tests
RUN useradd -u 10001 -m velo && mkdir /app/data && chown -R velo:velo /app
USER velo
EXPOSE 8080
CMD ["python","server.py","--host","0.0.0.0"]
