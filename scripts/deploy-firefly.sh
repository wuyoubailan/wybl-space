#!/usr/bin/env bash
set -euo pipefail
umask 022

state=/srv/wybl-space
web_root=/opt/1panel/apps/openresty/openresty/www/sites/wybl-space/index/firefly
releases="$web_root/releases"
checkout="$state/repository.git"
build_image=1panel/node:26.13.1
branch=main

exec 9>"$state/deploy.lock"
flock -n 9 || exit 0

git --git-dir="$checkout" fetch --no-tags origin "refs/heads/$branch:refs/remotes/origin/$branch"
revision=$(git --git-dir="$checkout" rev-parse "refs/remotes/origin/$branch")
release="$releases/$revision"

if [[ $(readlink "$web_root/current" || true) == "releases/$revision" && -s "$release/index.html" ]]; then
	printf 'Already serving %s\n' "$revision"
	exit 0
fi

if [[ ! -s "$release/index.html" ]]; then
	build=$(mktemp -d "$state/build.XXXXXXXX")
	stage=$(mktemp -d "$releases/.staging.XXXXXXXX")
	trap 'rm -rf -- "$build" "$stage"' EXIT
	git --git-dir="$checkout" archive "$revision" | tar -xf - -C "$build"
	sudo -n docker run --rm --pull=never \
		--user "$(id -u):$(id -g)" --cap-drop ALL --security-opt no-new-privileges \
		--mount "type=bind,src=$build,dst=/build" \
		--mount "type=bind,src=$state/cache,dst=/cache" \
		--workdir /build --entrypoint /bin/sh \
		-e HOME=/cache -e npm_config_cache=/cache/npm -e CI=true -e ASTRO_TELEMETRY_DISABLED=1 \
		"$build_image" -ec '
			npx --yes --package=pnpm@12.23.0 pnpm install --frozen-lockfile --store-dir /cache/pnpm
			npx --yes --package=pnpm@12.23.0 pnpm build
		'
	test -s "$build/dist/index.html"
	test -s "$build/dist/pagefind/pagefind.js"
	rsync -rlt --chmod=D755,F644 "$build/dist/" "$stage/"
	chmod 755 "$stage"
	mv -T -- "$stage" "$release"
fi

link_dir=$(mktemp -d "$web_root/.firefly-link.XXXXXXXX")
ln -s "releases/$revision" "$link_dir/current"
mv -Tf -- "$link_dir/current" "$web_root/current"
rmdir "$link_dir"
printf 'Published %s\n' "$revision"
