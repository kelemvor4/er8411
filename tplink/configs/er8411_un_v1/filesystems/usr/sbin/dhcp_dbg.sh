dhcp_dbg_open() {
    [ -f "/var/spool/cron/crontabs/root" ] && [ -f "/etc/config/dhcp_logrotate" ] && {
        kill -SIGUSR1 `pgrep dnsmasq`
        local tmp=`cat /var/spool/cron/crontabs/root | grep dhcp_logrotate`
        [ -z "$tmp" ] && {
            echo "* * * * * logrotate /etc/config/dhcp_logrotate" >> /var/spool/cron/crontabs/root
            /etc/init.d/cron restart
        }
    }
}

dhcp_dbg_close() {
    [ -f "/var/spool/cron/crontabs/root" ] && {
        kill -SIGUSR1 `pgrep dnsmasq`
        sed -i '/dhcp_logrotate/d' /var/spool/cron/crontabs/root
    }
}