#!/bin/bash

set -e  # Завершить при первой ошибке

# Конфигурация
CONFIG_DIR="/var/fast_ipfix_balancer/backend"
CONFIG_FILE="$CONFIG_DIR/.env"

IP_LIST=(
    "10.10.41.11"
    "10.10.41.12"
    "10.10.41.14"
    "10.10.41.15"
    "10.10.41.16"
)

# Функция для генерации строки BALANCER_SUB
generate_balancer_sub() {
    local dpi_id="$1"
    local suffix="$2"  # например, "01", "02", "03", "04"
    local proto="$3"   # например, "tcp"

    local subs=()
    for ip in "${IP_LIST[@]}"; do
        subs+=("${ip}/${dpi_id}${suffix}/${proto}")
    done
    IFS=','; echo "${subs[*]}"; IFS=$' \t\n'
}

# Валидация DPI_ID
read -p "Введите DPI_ID (целое число от 101 до 299): " DPI_ID

if ! [[ "$DPI_ID" =~ ^[0-9]+$ ]] || [ "$DPI_ID" -le 100 ] || [ "$DPI_ID" -ge 300 ]; then
    echo "Ошибка: DPI_ID должен быть целым числом в диапазоне (100, 300)." >&2
    exit 1
fi

# Установка пакета
echo "Установка пакета fast_ipfix_balancer..."
sudo yum install -y fast_ipfix_balancer

# Создание директории конфигурации
sudo mkdir -p "$CONFIG_DIR"

# Генерация конфигурации
{
    # FULLFLOW
    echo "IPFIX_FULLFLOW_PORT_TYPE[0]=tcp"
    echo "IPFIX_FULLFLOW_PORT[0]=1500"
    echo "IPFIX_FULLFLOW_ROTATE_MINUTES[0]=10"
    echo "IPFIX_FULLFLOW_DPI_ID[0]=-1"
    echo "IPFIX_FULLFLOW_BALANCER[0]=roundrobin"
    echo "IPFIX_FULLFLOW_BALANCER_SUB[0]=$(generate_balancer_sub "$DPI_ID" "01" "tcp")"
    echo "IPFIX_FULLFLOW_BALANCER_SUB_PROTO[0]=tcp"
    echo "IPFIX_FULLFLOW_BALANCER_AUTO[0]=1"
    echo ""

    # CLICKSTREAM
    echo "IPFIX_CLICKSTREAM_PORT_TYPE[0]=tcp"
    echo "IPFIX_CLICKSTREAM_PORT[0]=1501"
    echo "IPFIX_CLICKSTREAM_ROTATE_MINUTES[0]=12"
    echo "IPFIX_CLICKSTREAM_DPI_ID[0]=-1"
    echo "IPFIX_CLICKSTREAM_BALANCER[0]=roundrobin"
    echo "IPFIX_CLICKSTREAM_BALANCER_SUB[0]=$(generate_balancer_sub "$DPI_ID" "02" "tcp")"
    echo "IPFIX_CLICKSTREAM_BALANCER_SUB_PROTO[0]=tcp"
    echo "IPFIX_CLICKSTREAM_BALANCER_AUTO[0]=1"
    echo ""

    # DNSFLOW
    echo "IPFIX_DNSFLOW_PORT_TYPE[0]=tcp"
    echo "IPFIX_DNSFLOW_PORT[0]=1503"
    echo "IPFIX_DNSFLOW_ROTATE_MINUTES[0]=10"
    echo "IPFIX_DNSFLOW_DPI_ID[0]=-1"
    echo "IPFIX_DNSFLOW_BALANCER[0]=roundrobin"
    echo "IPFIX_DNSFLOW_BALANCER_SUB[0]=$(generate_balancer_sub "$DPI_ID" "03" "tcp")"
    echo "IPFIX_DNSFLOW_BALANCER_SUB_PROTO[0]=tcp"
    echo "IPFIX_DNSFLOW_BALANCER_AUTO[0]=1"
    echo ""

    # GTPFLOW (только если DPI_ID > 200)
    if [ "$DPI_ID" -gt 200 ]; then
        echo "IPFIX_GTPFLOW_PORT_TYPE[0]=tcp"
        echo "IPFIX_GTPFLOW_PORT[0]=1504"
        echo "IPFIX_GTPFLOW_ROTATE_MINUTES[0]=10"
        echo "IPFIX_GTPFLOW_DPI_ID[0]=-1"
        echo "IPFIX_GTPFLOW_BALANCER[0]=roundrobin"
        echo "IPFIX_GTPFLOW_BALANCER_SUB[0]=$(generate_balancer_sub "$DPI_ID" "04" "tcp")"
        echo "IPFIX_GTPFLOW_BALANCER_SUB_PROTO[0]=tcp"
        echo "IPFIX_GTPFLOW_BALANCER_AUTO[0]=1"
        echo ""
    fi
} | sudo tee "$CONFIG_FILE" > /dev/null

echo "Конфигурация успешно записана в $CONFIG_FILE"
cat $CONFIG_FILE
echo "Готово!"
