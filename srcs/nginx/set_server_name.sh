#!/bin/sh

NGINX_DIR="srcs/nginx"
NGINX_CONF="${NGINX_DIR}/nginx.conf"
NGINX_CONF_BACKUP="${NGINX_DIR}/nginx.conf.bak"
NGINX_TEMPLATE_CONF="${NGINX_DIR}/nginx.template.conf"

if [ -f "${NGINX_CONF}" ]; then
	cp ${NGINX_CONF} ${NGINX_CONF_BACKUP}
	echo "Previous configuration backed up at ${NGINX_CONF_BACKUP}."
fi
cp ${NGINX_TEMPLATE_CONF} ${NGINX_CONF}

use_hostname ()
{
	export SERVER_NAME=$(hostname)
}

use_domain ()
{
	if [ -n "${DOMAIN}" ]; then
		export SERVER_NAME=${DOMAIN}
	else
		export SERVER_NAME="ENTER_YOUR_DOMAIN_HERE"
	fi
}

main ()
{
	SERVICE="$1"
	if [ $# -gt 0 ]; then
		shift
	else
		echo "Usage: $0 {use_hostname|use_domain}"
		exit 1
	fi
	if [ "$SERVICE" = "interactive" ]; then
		read -p "Please choose between {use_hostname|use_domain}: " choice
		choice=${choice:-use_hostname} # Default to 'use_hostname' if no input is provided
		export SERVICE="$choice"
	fi
	if [ "$SERVICE" = "use_hostname" ]; then
		use_hostname "$@"
	elif [ "$SERVICE" = "use_domain" ]; then
		use_domain "$@"
	else
		echo "Usage: $0 {use_hostname|use_domain}"
		exit 1
	fi
}

main "$@"

if [ -z "${SERVER_NAME}" ]; then
	echo "SERVER_NAME is not defined, critical error. Please set the DOMAIN environment variable."
	exit 1
fi

sed -i -E "s|(server_name\s+)(www\.)?[^;]*|\1\2${SERVER_NAME}|g" ${NGINX_DIR}/nginx.conf
