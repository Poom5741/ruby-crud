# Multi-stage Dockerfile for Ruby on Rails development
#
# WHY MULTI-STAGE BUILDS?
# Stage 1 ("base") installs all build tools and compiles native Ruby gems.
# Stage 2 ("final") copies only the compiled gems and app code — no build tools.
# This keeps the production image smaller and reduces the attack surface.
#
# For DEVELOPMENT, both stages run (we want fast rebuilds with volume mounts).
# For PRODUCTION, the final image is deployed without the ~500MB of build tools.

# ============================================================
# Stage 1: base — system dependencies and gem compilation
# ============================================================
FROM ruby:3.3-slim AS base

# Install build tools (needed to compile native gems like pg, nokogiri, etc.)
# libpq-dev: PostgreSQL client library headers for the 'pg' gem
# libvips: Image processing library required by Active Storage for image variants
#           (resize_to_limit, crop, etc.). Rails 7+ defaults to libvips over ImageMagick.
# build-essential: C compiler + make for compiling native extensions
# git: Required by Bundler for gems installed from git sources
# curl: Needed by some gem install scripts
RUN apt-get update -qq && \
    apt-get install -y \
      build-essential \
      libpq-dev \
      libvips \
      libyaml-dev \
      git \
      curl \
    && rm -rf /var/lib/apt/lists/*

# Set working directory for all subsequent commands
WORKDIR /rails

# Set environment variables for production-like behavior
# RAILS_ENV defaults to development; override with environment section in compose
ENV RAILS_ENV=development \
    BUNDLE_PATH=/usr/local/bundle

# ============================================================
# Stage 2: Install gems
# ============================================================

# Copy only Gemfile and Gemfile.lock first (Docker layer caching optimization).
# If these files haven't changed, Docker reuses the cached layer and skips
# the expensive 'bundle install' step. Only copy the rest of the app AFTER gems.
COPY Gemfile Gemfile.lock ./

# Install gems specified in Gemfile.lock
# --jobs=4: parallel gem installation for speed
# --retry=3: retry failed gem downloads (useful in CI environments)
RUN bundle install --jobs=4 --retry=3

# ============================================================
# Stage 3: Copy application code
# ============================================================

# Copy all application code into the container.
# In development, this is OVERRIDDEN by the volume mount in docker-compose.yml,
# so changes to app code don't require a rebuild. The COPY here is for
# production builds where no volume mount is used.
COPY . .

# Expose port 3000 (Rails default). This is documentation — it doesn't open
# the port automatically. The port mapping in docker-compose.yml does that.
EXPOSE 3000

# Default command: start Rails server bound to 0.0.0.0
# WHY -b 0.0.0.0? By default, Rails binds to 127.0.0.1 (localhost only).
# Inside Docker, the container's localhost isn't accessible from outside.
# Binding to 0.0.0.0 makes the server listen on all network interfaces,
# which lets Docker forward the port from host to container.
CMD ["bin/rails", "server", "-b", "0.0.0.0"]
