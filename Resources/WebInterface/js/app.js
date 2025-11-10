// HomeVault Web Interface JavaScript

class HomeVaultApp {
    constructor() {
        this.apiBaseURL = window.location.origin + '/api/v1';
        this.authToken = localStorage.getItem('authToken');
        this.deviceId = this.getOrCreateDeviceId();
        this.currentFiles = [];

        this.init();
    }

    // Initialize the application
    init() {
        // Check if already logged in
        if (this.authToken) {
            this.verifyTokenAndShowDashboard();
        } else {
            this.showScreen('login-screen');
        }

        // Setup event listeners
        this.setupEventListeners();
    }

    // Setup all event listeners
    setupEventListeners() {
        // Login form
        const loginForm = document.getElementById('login-form');
        if (loginForm) {
            loginForm.addEventListener('submit', (e) => this.handleLogin(e));
        }

        // Logout button
        const logoutBtn = document.getElementById('logout-btn');
        if (logoutBtn) {
            logoutBtn.addEventListener('click', () => this.handleLogout());
        }

        // Refresh button
        const refreshBtn = document.getElementById('refresh-btn');
        if (refreshBtn) {
            refreshBtn.addEventListener('click', () => this.refreshDashboard());
        }

        // Upload button
        const uploadBtn = document.getElementById('upload-btn');
        const fileInput = document.getElementById('file-input');
        if (uploadBtn && fileInput) {
            uploadBtn.addEventListener('click', () => fileInput.click());
            fileInput.addEventListener('change', (e) => this.handleFileUpload(e));
        }
    }

    // Device ID management
    getOrCreateDeviceId() {
        let deviceId = localStorage.getItem('deviceId');
        if (!deviceId) {
            deviceId = this.generateUUID();
            localStorage.setItem('deviceId', deviceId);
        }
        return deviceId;
    }

    generateUUID() {
        return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, function(c) {
            const r = Math.random() * 16 | 0;
            const v = c === 'x' ? r : (r & 0x3 | 0x8);
            return v.toString(16);
        });
    }

    // Screen management
    showScreen(screenId) {
        document.querySelectorAll('.screen').forEach(screen => {
            screen.classList.remove('active');
        });
        document.getElementById(screenId)?.classList.add('active');
    }

    // Authentication
    async handleLogin(e) {
        e.preventDefault();

        const username = document.getElementById('username').value;
        const password = document.getElementById('password').value;
        const totpCode = document.getElementById('totp').value || null;
        const loginBtn = document.getElementById('login-btn');
        const loginError = document.getElementById('login-error');

        // Show loading state
        loginBtn.querySelector('span').style.display = 'none';
        loginBtn.querySelector('.spinner').classList.remove('hidden');
        loginBtn.disabled = true;
        loginError.classList.add('hidden');

        try {
            const response = await fetch(`${this.apiBaseURL}/auth/login`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                },
                body: JSON.stringify({
                    username,
                    password,
                    totpCode,
                    deviceId: this.deviceId,
                    deviceName: this.getDeviceName()
                })
            });

            const data = await response.json();

            if (data.success) {
                this.authToken = data.token;
                localStorage.setItem('authToken', this.authToken);
                this.showScreen('dashboard-screen');
                await this.refreshDashboard();
            } else if (data.requires2FA) {
                // Show 2FA input
                document.getElementById('totp-group').classList.remove('hidden');
                document.getElementById('totp').focus();
                this.showError('Please enter your 2FA code');
            } else {
                this.showError(data.message || 'Login failed');
            }
        } catch (error) {
            console.error('Login error:', error);
            this.showError('Connection failed. Please check if the server is running.');
        } finally {
            // Reset button state
            loginBtn.querySelector('span').style.display = 'inline';
            loginBtn.querySelector('.spinner').classList.add('hidden');
            loginBtn.disabled = false;
        }
    }

    async handleLogout() {
        try {
            await fetch(`${this.apiBaseURL}/auth/logout`, {
                method: 'POST',
                headers: {
                    'Authorization': `Bearer ${this.authToken}`
                }
            });
        } catch (error) {
            console.error('Logout error:', error);
        }

        // Clear local storage
        localStorage.removeItem('authToken');
        this.authToken = null;

        // Show login screen
        this.showScreen('login-screen');
    }

    async verifyTokenAndShowDashboard() {
        try {
            const response = await fetch(`${this.apiBaseURL}/server/status`, {
                headers: {
                    'Authorization': `Bearer ${this.authToken}`
                }
            });

            if (response.ok) {
                this.showScreen('dashboard-screen');
                await this.refreshDashboard();
            } else {
                // Token invalid
                localStorage.removeItem('authToken');
                this.authToken = null;
                this.showScreen('login-screen');
            }
        } catch (error) {
            console.error('Token verification error:', error);
            this.showScreen('login-screen');
        }
    }

    // Dashboard
    async refreshDashboard() {
        await Promise.all([
            this.loadServerStatus(),
            this.loadFiles()
        ]);
    }

    async loadServerStatus() {
        try {
            const response = await fetch(`${this.apiBaseURL}/server/status`, {
                headers: {
                    'Authorization': `Bearer ${this.authToken}`
                }
            });

            if (response.ok) {
                const status = await response.json();

                // Update stats
                document.getElementById('storage-used').textContent =
                    this.formatBytes(status.storageUsedBytes);
                document.getElementById('total-files').textContent =
                    status.totalFiles.toLocaleString();
                document.getElementById('connected-devices').textContent =
                    status.connectedDevices;
                document.getElementById('network-status').textContent =
                    status.networkMode === 'local' ? 'Local Network' : 'Remote';
            }
        } catch (error) {
            console.error('Failed to load server status:', error);
        }
    }

    async loadFiles() {
        try {
            const response = await fetch(`${this.apiBaseURL}/files`, {
                headers: {
                    'Authorization': `Bearer ${this.authToken}`
                }
            });

            if (response.ok) {
                const data = await response.json();
                this.currentFiles = data.files;
                this.renderFiles(data.files);
            }
        } catch (error) {
            console.error('Failed to load files:', error);
        }
    }

    renderFiles(files) {
        const fileList = document.getElementById('file-list');

        if (files.length === 0) {
            fileList.innerHTML = `
                <div class="empty-state">
                    <svg width="64" height="64" viewBox="0 0 24 24" fill="none" stroke="currentColor" opacity="0.3">
                        <path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"/>
                    </svg>
                    <h3>No files yet</h3>
                    <p>Upload your first file to get started</p>
                </div>
            `;
            return;
        }

        fileList.innerHTML = files.map(file => `
            <div class="file-item" data-file-id="${file.id}">
                <div class="file-icon">
                    <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor">
                        ${file.isDirectory
                            ? '<path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"/>'
                            : '<path d="M13 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V9z"/><polyline points="13 2 13 9 20 9"/>'
                        }
                    </svg>
                </div>
                <div class="file-info">
                    <div class="file-name">${this.escapeHtml(file.name)}</div>
                    <div class="file-meta">
                        ${this.formatBytes(file.size)} •
                        ${this.formatDate(file.modifiedAt)}
                    </div>
                </div>
                <div class="file-actions">
                    <button class="btn btn-icon" onclick="app.downloadFile('${file.path}')" title="Download">
                        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor">
                            <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4M7 10l5 5 5-5M12 15V3"/>
                        </svg>
                    </button>
                    <button class="btn btn-icon" onclick="app.deleteFile('${file.path}')" title="Delete">
                        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor">
                            <polyline points="3 6 5 6 21 6"/>
                            <path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/>
                        </svg>
                    </button>
                </div>
            </div>
        `).join('');
    }

    // File operations
    async handleFileUpload(e) {
        const files = Array.from(e.target.files);
        if (files.length === 0) return;

        for (const file of files) {
            await this.uploadFile(file);
        }

        // Clear input
        e.target.value = '';

        // Refresh file list
        await this.loadFiles();
    }

    async uploadFile(file) {
        try {
            // Read file as ArrayBuffer
            const arrayBuffer = await file.arrayBuffer();
            const data = new Uint8Array(arrayBuffer);

            // Calculate SHA-256 hash
            const hashBuffer = await crypto.subtle.digest('SHA-256', data);
            const hashArray = Array.from(new Uint8Array(hashBuffer));
            const sha256Hash = hashArray.map(b => b.toString(16).padStart(2, '0')).join('');

            // TODO: Encrypt file data before upload (for MVP, sending as-is)

            const response = await fetch(`${this.apiBaseURL}/files`, {
                method: 'POST',
                headers: {
                    'Authorization': `Bearer ${this.authToken}`,
                    'Content-Type': 'application/json'
                },
                body: JSON.stringify({
                    name: file.name,
                    path: file.name,
                    data: Array.from(data),
                    sha256Hash: sha256Hash,
                    isDirectory: false
                })
            });

            if (!response.ok) {
                throw new Error('Upload failed');
            }

            console.log(`Uploaded: ${file.name}`);
        } catch (error) {
            console.error('File upload error:', error);
            alert(`Failed to upload ${file.name}`);
        }
    }

    async downloadFile(path) {
        try {
            const response = await fetch(`${this.apiBaseURL}/files/${encodeURIComponent(path)}`, {
                headers: {
                    'Authorization': `Bearer ${this.authToken}`
                }
            });

            if (response.ok) {
                const blob = await response.blob();
                const url = window.URL.createObjectURL(blob);
                const a = document.createElement('a');
                a.href = url;
                a.download = path.split('/').pop();
                document.body.appendChild(a);
                a.click();
                window.URL.revokeObjectURL(url);
                document.body.removeChild(a);
            }
        } catch (error) {
            console.error('Download error:', error);
            alert('Failed to download file');
        }
    }

    async deleteFile(path) {
        if (!confirm(`Are you sure you want to delete "${path}"?`)) {
            return;
        }

        try {
            const response = await fetch(`${this.apiBaseURL}/files/${encodeURIComponent(path)}`, {
                method: 'DELETE',
                headers: {
                    'Authorization': `Bearer ${this.authToken}`
                }
            });

            if (response.ok) {
                await this.loadFiles();
            } else {
                throw new Error('Delete failed');
            }
        } catch (error) {
            console.error('Delete error:', error);
            alert('Failed to delete file');
        }
    }

    // Utilities
    showError(message) {
        const errorEl = document.getElementById('login-error');
        errorEl.textContent = message;
        errorEl.classList.remove('hidden');
    }

    formatBytes(bytes) {
        if (bytes === 0) return '0 Bytes';
        const k = 1024;
        const sizes = ['Bytes', 'KB', 'MB', 'GB', 'TB'];
        const i = Math.floor(Math.log(bytes) / Math.log(k));
        return Math.round(bytes / Math.pow(k, i) * 100) / 100 + ' ' + sizes[i];
    }

    formatDate(dateString) {
        const date = new Date(dateString);
        const now = new Date();
        const diffMs = now - date;
        const diffMins = Math.floor(diffMs / 60000);
        const diffHours = Math.floor(diffMs / 3600000);
        const diffDays = Math.floor(diffMs / 86400000);

        if (diffMins < 1) return 'Just now';
        if (diffMins < 60) return `${diffMins} min ago`;
        if (diffHours < 24) return `${diffHours} hour${diffHours > 1 ? 's' : ''} ago`;
        if (diffDays < 7) return `${diffDays} day${diffDays > 1 ? 's' : ''} ago`;

        return date.toLocaleDateString();
    }

    escapeHtml(text) {
        const div = document.createElement('div');
        div.textContent = text;
        return div.innerHTML;
    }

    getDeviceName() {
        const ua = navigator.userAgent;
        if (ua.includes('Mac')) return 'Mac Browser';
        if (ua.includes('iPhone')) return 'iPhone Browser';
        if (ua.includes('iPad')) return 'iPad Browser';
        if (ua.includes('Android')) return 'Android Browser';
        if (ua.includes('Windows')) return 'Windows Browser';
        return 'Web Browser';
    }
}

// Initialize app when DOM is ready
let app;
if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', () => {
        app = new HomeVaultApp();
    });
} else {
    app = new HomeVaultApp();
}
