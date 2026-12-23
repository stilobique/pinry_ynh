#!/bin/bash

#=================================================
# COMMON VARIABLES AND CUSTOM HELPERS
#=================================================

# Upstream builds its frontend with Node 18 + pnpm 9 (see Dockerfile.autobuild)
nodejs_version="18"
pnpm_version="9"

# Since v2.2.1 Pinry runs on Django 5.2 LTS / Pillow 11 and needs Python 3.10+; upstream ships Python 3.12.
# uv provides that standalone interpreter, independently of the Debian version.
python_version="3.12"

# Convert a YunoHost boolean setting (1/0, true/false, yes/no) to a Python literal
_pinry_py_bool() {
    case "${1:-0}" in
        1 | true | True | yes) echo "True" ;;
        *) echo "False" ;;
    esac
}

# Run a command as the app user with uv/npm caches kept inside the install dir
_pinry_exec() {
    ynh_exec_as_app env \
        HOME="$install_dir" \
        XDG_CACHE_HOME="$install_dir/.cache" \
        XDG_DATA_HOME="$install_dir/.cache/share" \
        UV_CACHE_DIR="$install_dir/.cache/uv" \
        UV_PYTHON_INSTALL_DIR="$install_dir/python" \
        UV_PYTHON_PREFERENCE="only-managed" \
        UV_NO_CONFIG=1 \
        npm_config_cache="$install_dir/.cache/npm" \
        "$@"
}

# Run a Django management command
_pinry_manage() {
    (
        cd "$install_dir"
        ynh_exec_as_app env DJANGO_SETTINGS_MODULE="pinry.settings.yunohost" \
            "$install_dir/venv/bin/python" manage.py "$@"
    )
}

# Download Python $python_version with uv and install the pinned upstream requirements in a venv
_pinry_build_backend() {
    ynh_setup_source --dest_dir="$install_dir/uv" --source_id="uv"

    # Upstream's requirements.txt points to a Chinese PyPI mirror: use the official index instead
    grep -v -- '^--index-url' "$install_dir/requirements.txt" > "$install_dir/requirements.ynh.txt"

    ynh_safe_rm "$install_dir/venv"
    chown -R "$app:www-data" "$install_dir"

    # uv reports its progress on stderr: only show it if something fails
    ynh_hide_warnings _pinry_exec "$install_dir/uv/uv" python install "$python_version"
    ynh_hide_warnings _pinry_exec "$install_dir/uv/uv" venv --python "$python_version" "$install_dir/venv"
    ynh_hide_warnings _pinry_exec "$install_dir/uv/uv" pip install --python "$install_dir/venv/bin/python" \
        -r "$install_dir/requirements.ynh.txt"

    ynh_safe_rm "$install_dir/.cache"
}

# Build the Vue single page application into pinry-spa/dist
_pinry_build_frontend() {
    ynh_nodejs_install

    chown -R "$app:www-data" "$install_dir"
    (
        cd "$install_dir/pinry-spa"
        local node_path="${path_with_nodejs:-$PATH}"
        ynh_hide_warnings _pinry_exec PATH="$node_path" npx --yes "pnpm@$pnpm_version" install --frozen-lockfile
        ynh_hide_warnings _pinry_exec PATH="$node_path" npx --yes "pnpm@$pnpm_version" build
    )

    # Node is only needed at build time: drop the dependencies once built
    ynh_safe_rm "$install_dir/pinry-spa/node_modules"
    ynh_safe_rm "$install_dir/.cache"
}

# Generate Pinry's Django settings from conf/settings.py
_pinry_add_config() {
    public_py=$(_pinry_py_bool "${public:-1}")
    allow_registration_py=$(_pinry_py_bool "${allow_registration:-0}")

    ynh_config_add --template="settings.py" --destination="$install_dir/pinry/settings/yunohost.py"
    chmod 400 "$install_dir/pinry/settings/yunohost.py"
    chown "$app:$app" "$install_dir/pinry/settings/yunohost.py"
}

# Use Pinry's logo for the portal tile, as the app is not in YunoHost's catalog.
# A logo already set by the admin is kept, unless --force is given.
_pinry_set_logo() {
    local logo="$install_dir/pinry-spa/public/favicon.png"
    [ -f "$logo" ] || return 0
    if [ "${1:-}" != "--force" ] \
        && yunohost user permission info "$app.main" --output-as json | grep -q '"logo_hash": *"[^"]'; then
        return 0
    fi
    yunohost user permission update "$app.main" --logo "$logo"
}

# Apply database migrations and collect static files
_pinry_setup_django() {
    mkdir -p "$data_dir/media" "/var/log/$app"
    chown -R "$app:www-data" "$data_dir"
    chown -R "$app:$app" "/var/log/$app"

    _pinry_manage migrate --noinput
    _pinry_manage collectstatic --noinput --clear
}
