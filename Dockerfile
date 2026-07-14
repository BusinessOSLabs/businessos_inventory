# Stage 1: Build the Flutter web application
FROM ubuntu:24.04 AS build

ENV DEBIAN_FRONTEND=noninteractive
ENV FLUTTER_HOME=/opt/flutter
ENV PATH="${FLUTTER_HOME}/bin:${FLUTTER_HOME}/bin/cache/dart-sdk/bin:${PATH}"

RUN apt-get update && apt-get install -y \
    ca-certificates \
    curl \
    git \
    unzip \
    xz-utils \
    zip \
    libglu1-mesa \
    && rm -rf /var/lib/apt/lists/*

# Install the exact Flutter version required by the project
RUN git clone \
    --depth 1 \
    --branch 3.44.6 \
    https://github.com/flutter/flutter.git \
    ${FLUTTER_HOME}

RUN git config --global --add safe.directory ${FLUTTER_HOME} \
    && flutter config --enable-web \
    && flutter precache --web \
    && flutter --version

WORKDIR /app

# Copy dependency files first for Docker layer caching
COPY pubspec.yaml pubspec.lock ./

RUN flutter pub get

# Copy the remaining project files
COPY . .

RUN flutter build web --release


# Stage 2: Serve the compiled Flutter application with Nginx
FROM nginx:alpine

RUN rm -rf /usr/share/nginx/html/*

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/web /usr/share/nginx/html

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
