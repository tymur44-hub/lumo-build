FROM python:3.12-slim-bookworm AS base
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1
RUN apt-get update && apt-get install -y --no-install-recommends fonts-dejavu-core ca-certificates && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY server.py regions.json compact_db.py ./
FROM base AS build-data
RUN apt-get update && apt-get install -y --no-install-recommends curl osmium-tool && rm -rf /var/lib/apt/lists/*
COPY import_osm.py build_graph.py prepare-image.sh ./
COPY tests ./tests
# Set to a new value when you want to rebuild from fresh OSM extracts.
ARG VELO_DATA_REV=2026-12-27
RUN echo "Velo data revision: $VELO_DATA_REV" && bash prepare-image.sh
FROM build-data AS package-data
COPY pack-runtime.sh ./
RUN bash pack-runtime.sh
FROM scratch AS release-bundle
COPY --from=package-data /export /
FROM base AS railway
# The free plan's 500 MB volume is not used. All data is read-only in the image.
COPY --from=build-data /app/data /app/data
RUN useradd -u 10001 -m velo && chmod -R a+rX /app/data
USER velo
ENV PORT=8080
EXPOSE 8080
CMD ["python","server.py","--host","0.0.0.0"]
