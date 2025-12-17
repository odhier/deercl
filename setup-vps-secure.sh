#!/bin/bash

# VPS Setup Script for Android Cloud Phone
# Security-focused setup script

echo "=== VPS Security & Setup Script ==="
echo "Setting up secure VPS environment..."
echo

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   print_error "This script must be run as root"
   exit 1
fi

# Update system
echo "1. Updating system..."
apt update && apt upgrade -y
print_success "System updated"

# Install essential packages
echo "2. Installing essential packages..."
apt install -y \
    curl \
    wget \
    git \
    nano \
    htop \
    net-tools \
    ufw \
    fail2ban \
    software-properties-common \
    apt-transport-https \
    ca-certificates \
    gnupg \
    lsb-release

print_success "Essential packages installed"

# Setup firewall
echo "3. Setting up firewall..."
ufw default deny incoming
ufw default allow outgoing
ufw allow ssh
ufw allow 7800  # AAPanel
ufw allow 80    # HTTP
ufw allow 443   # HTTPS
ufw allow 3001  # Backend API
ufw allow 8080  # WebRTC Streaming

# Enable firewall
yes | ufw enable
print_success "Firewall configured"

# Setup fail2ban
echo "4. Configuring fail2ban..."
cat > /etc/fail2ban/jail.local << 'EOF'
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5

[sshd]
enabled = true
port = ssh
filter = sshd
logpath = /var/log/auth.log
maxretry = 3
EOF

systemctl enable fail2ban
systemctl start fail2ban
print_success "Fail2ban configured"

# Create new user (recommended)
echo "5. Creating new user..."
read -p "Enter new username (default: cloudphone): " NEW_USER
NEW_USER=${NEW_USER:-cloudphone}

if ! id "$NEW_USER" &>/dev/null; then
    useradd -m -s /bin/bash "$NEW_USER"
    usermod -aG sudo "$NEW_USER"
    
    # Set password for new user
    echo "Setting password for $NEW_USER..."
    passwd "$NEW_USER"
    
    print_success "User $NEW_USER created"
else
    print_warning "User $NEW_USER already exists"
fi

# Setup SSH security
echo "6. Securing SSH..."
read -p "Enter new SSH port (default: 22): " SSH_PORT
SSH_PORT=${SSH_PORT:-22}

# Backup SSH config
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup

# Update SSH config
sed -i "s/#Port 22/Port $SSH_PORT/" /etc/ssh/sshd_config
sed -i 's/#PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config
sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config
sed -i 's/X11Forwarding yes/X11Forwarding no/' /etc/ssh/sshd_config

# Restart SSH
systemctl restart sshd
print_success "SSH security configured (Port: $SSH_PORT)"

# Install Docker
echo "7. Installing Docker..."
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# Add user to docker group
usermod -aG docker "$NEW_USER"
print_success "Docker installed"

# Install Docker Compose
echo "8. Installing Docker Compose..."
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose
print_success "Docker Compose installed"

# Install Node.js
echo "9. Installing Node.js..."
curl -fsSL https://deb.nodesource.com/setup_18.x | bash -
apt install -y nodejs
print_success "Node.js installed"

# Install Python3 and pip
echo "10. Installing Python3..."
apt install -y python3 python3-pip python3-venv
print_success "Python3 installed"

# Setup system monitoring
echo "11. Setting up monitoring..."
apt install -y nethogs iotop
print_success "Monitoring tools installed"

# Clean up
echo "12. Cleaning up..."
apt autoremove -y
apt autoclean -y
print_success "Cleanup completed"

echo
echo "=== Setup Complete ==="
echo
echo "Next steps:"
echo "1. Login with new user: $NEW_USER"
echo "2. Install AAPanel if needed"
echo "3. Change SSH port to $SSH_PORT"
echo "4. Setup your Android Cloud Phone application"
echo
echo "Security notes:"
echo "- Root login has been disabled"
echo "- Firewall is active"
echo "- Fail2ban is protecting against brute force"
echo "- Change default passwords"
echo
echo "Reboot recommended for all changes to take effect."
read -p "Reboot now? (y/N): " REBOOT
if [[ $REBOOT =~ ^[Yy]$ ]]; then
    reboot
fi
