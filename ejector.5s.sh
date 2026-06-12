#!/bin/bash
#
# <bitbar.title>Ejector</bitbar.title>
# <bitbar.version>v1.2</bitbar.version>
# <bitbar.author>Carlson Orozco</bitbar.author>
# <bitbar.author.github>carlsonorozco</bitbar.author.github>
# <bitbar.desc>Ejector is a plugin for BitBar that enables you to eject all mounted disk / drive / installers / USB connected drives and volumes instantly.</bitbar.desc>
# <bitbar.image>https://raw.githubusercontent.com/carlsonorozco/ejector/master/image.png</bitbar.image>
# <bitbar.abouturl>https://github.com/carlsonorozco/ejector</bitbar.abouturl>

drives=( $(df -Hl | grep /Volumes/ | sed 's/.*\/Volumes\/*//') )

if [ "$1" = 'eject' ]; then
    status=$(diskutil eject "$2" | sed -e 's/\/Volumes\///g')
    if [ "$status" = "" ]; then
        osascript -e "display notification \"Disk $2 failed to eject\" with title \"Ejector\""
    else
        osascript -e "display notification \"$status\" with title \"Ejector\""
    fi

    exit
fi

if [ "$1" = 'ejectall' ]; then
    if [ -z "$2" ]; then
        osascript -e '
        try
            tell application "Finder"
                eject the disks
                display notification "Successfully ejected disks." with title "Ejector"
            end tell
        on error
            display notification "Unable to eject all disks." with title "Ejector"
        end try'

        exit
    fi

    protocol_type=$2
    protocol_type="${protocol_type/dmgs/Disk Image}"
    protocol_type="${protocol_type/usbs/USB}"

    IFS=$'**********'
    for details in $( diskutil info -all ); do
        name=$(echo "$details" | grep "Volume Name:" | sed 's/.*Volume Name:[[:space:]]*//')
        ! [[ ${drives[*]} =~ $name ]] && continue
        protocol=$(echo "$details" | grep "Protocol:" | sed 's/.*Protocol:[[:space:]]*//')
        mount_point=$(echo "$details" | grep "Mount Point:" | sed 's/.*Mount Point:[[:space:]]*//')
        [[ "$protocol_type" = "$protocol" ]] && ./"$0" eject "$mount_point"
    done
    exit
fi

total_dmg=0
total_usb=0

if [ ${#drives[@]} = 0 ]; then
    echo "| sfimage=externaldrive"
    exit
fi

echo "| sfimage=externaldrive.fill"
echo '---'

IFS=$'**********'
for details in $( diskutil info -all ); do
    name=$(echo "$details" | grep "Volume Name:" | sed 's/.*Volume Name:[[:space:]]*//')
    ! [[ ${drives[*]} =~ $name ]] && continue

    mount_point=$(echo "$details" | grep "Mount Point:" | sed 's/.*Mount Point:[[:space:]]*//')
    protocol=$(echo "$details" | grep "Protocol:" | sed 's/.*Protocol:[[:space:]]*//')

    # Skip internal volumes (only show USB drives and disk images)
    [[ $protocol != 'USB' && $protocol != 'Disk Image' ]] && continue

    # Support APFS containers which report free space as "Container Free Space"
    free_space=$(echo "$details" | grep -E "Volume (Available|Free) Space:|Container Free Space:" | \
        sed 's/.*Free Space:[[:space:]]*//;s/.*Available Space:[[:space:]]*//' | \
        grep -oE '[0-9]+\.[0-9]+ [KMGT]B' | head -1)
    total_size=$(echo "$details" | grep -E "Container Total Space:|Disk Size:|Total Size:" | \
        grep -oE '[0-9]+\.[0-9]+ [KMGT]B' | head -1)

    [[ $protocol = 'Disk Image' ]] && ((total_dmg++))
    [[ $protocol = 'USB' ]] && ((total_usb++))

    echo "$name | sfimage=externaldrive bash='$0' param1=eject param2=$mount_point terminal=false"
    echo "├─ Available: $free_space | sfimage=gauge.with.needle"
    echo "└─ Capacity: $total_size | sfimage=internaldrive"
done

if [ ${#drives[@]} -ge 2 ]; then
    echo '---'
    [ $((total_dmg)) -ge 2 ] && echo "Eject All Disk Images | sfimage=eject.fill color=red bash='$0' param1=ejectall param2=dmgs terminal=false"
    [ $((total_usb)) -ge 2 ] && echo "Eject All Physical Volumes | sfimage=eject.fill color=red bash='$0' param1=ejectall param2=usbs terminal=false"
    echo "Eject All | sfimage=eject.circle.fill color=red bash='$0' param1=ejectall terminal=false"
fi
