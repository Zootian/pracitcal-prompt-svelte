# syntax=docker/dockerfile:1

# use the official Bun image
# see all versions at https://hub.docker.com/r/oven/bun/tags
FROM oven/bun:alpine AS base
WORKDIR /app

# install dependencies into temp directory
# this will cache them and speed up future builds
FROM base AS install
COPY package.json bun.lock /temp/dev/
RUN cd /temp/dev && bun --bun install --frozen-lockfile

# install with --production (exclude devDependencies)
COPY package.json bun.lock /temp/prod/
RUN cd /temp/prod && bun --bun install --frozen-lockfile --production

# copy node_modules from temp directory
# then copy all (non-ignored) project files into the image
FROM base AS prerelease
COPY --from=install /temp/dev/node_modules node_modules
COPY . .

# tests & build
ENV NODE_ENV=production
# RUN bun --bun test
RUN --mount=type=secret,id=DATABASE_URL,required=true \
    --mount=type=secret,id=BETTER_AUTH_SECRET,required=true \
    sh -lc 'export DATABASE_URL="$(cat /run/secrets/DATABASE_URL)"; \
            export BETTER_AUTH_SECRET="$(cat /run/secrets/BETTER_AUTH_SECRET)"; \
            bun --bun run build'

# copy production dependencies and source code into final image
FROM base AS release
ENV NODE_ENV=production

# copy production dependencies
COPY --from=install --chown=bun:bun /temp/prod/node_modules node_modules
# copy built source code
COPY --from=prerelease --chown=bun:bun /app/build ./build
# copy package.json and bun.lock
COPY --from=prerelease --chown=bun:bun \
    /app/package.json \
    /app/bun.lock \
    ./

# run the app
USER bun
EXPOSE 3000
CMD [ "bun", "run", "build/index.js" ]