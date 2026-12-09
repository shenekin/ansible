# Ansible Control node installation

# Ubuntu 24.04

sudo apt update

sudo apt install -y python3.12 python3.12-venv python3-pip

python3.12 -m venv ~/ansible-venv

source ~/ansible-venv/bin/activate

pip install --upgrade pip

pip install "ansible-core==2.21.*"

ansible --version