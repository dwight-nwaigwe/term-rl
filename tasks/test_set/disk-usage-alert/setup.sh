cat > df.txt <<'EOF'
Filesystem     1024-blocks      Used Available Capacity Mounted on
/dev/sda1         51474912  43752676   5084628      90% /
tmpfs              8165140         0   8165140       0% /dev/shm
/dev/sdb1        515928320 438538080  51158556      90% /data
/dev/sdc1        103081248  86588248  11234524      89% /var/lib/docker
/dev/sdd1         10255636   8204508   1510544      85% /mnt/USB Backup
/dev/sde1        206293688 173286696  22510796      84% /srv
//nas/share     1048576000 996147200  52428800      95% /mnt/nas share
/dev/sdf1          5160576    516057   4382071       9% /boot
EOF
