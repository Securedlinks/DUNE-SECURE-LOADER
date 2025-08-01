// Dashboard JavaScript for COLDBIND Script Host

let currentRepo = null;
let currentFile = null;

// Initialize dashboard
document.addEventListener('DOMContentLoaded', () => {
    loadRepositories();
});

// Authentication
function logout() {
    if (confirm('Are you sure you want to logout?')) {
        window.location.href = '/logout';
    }
}

// Repository Management
async function loadRepositories() {
    try {
        const response = await fetch('/api/repositories');
        const repos = await response.json();
        
        const repoList = document.getElementById('repoList');
        repoList.innerHTML = '';
        
        if (repos.length === 0) {
            repoList.innerHTML = '<p style="color: #999; text-align: center; padding: 20px;">No repositories yet</p>';
            return;
        }
        
        repos.forEach(repo => {
            const repoItem = document.createElement('div');
            repoItem.className = 'repo-item';
            repoItem.textContent = repo;
            repoItem.onclick = () => selectRepository(repo);
            repoList.appendChild(repoItem);
        });
    } catch (error) {
        console.error('Failed to load repositories:', error);
        showError('Failed to load repositories');
    }
}

function selectRepository(repoName) {
    currentRepo = repoName;
    
    // Update active repo in sidebar
    document.querySelectorAll('.repo-item').forEach(item => {
        item.classList.remove('active');
        if (item.textContent === repoName) {
            item.classList.add('active');
        }
    });
    
    // Show repo panel and hide others
    hideAllPanels();
    document.getElementById('repoPanel').classList.remove('hidden');
    document.getElementById('repoTitle').textContent = repoName;
    
    loadRepositoryFiles(repoName);
}

async function loadRepositoryFiles(repoName) {
    try {
        const response = await fetch(`/api/repositories/${repoName}/files`);
        const files = await response.json();
        
        const fileList = document.getElementById('fileList');
        fileList.innerHTML = '';
        
        if (files.length === 0) {
            fileList.innerHTML = '<p style="color: #999; text-align: center; padding: 20px;">No scripts in this repository</p>';
            return;
        }
        
        files.forEach(file => {
            const fileItem = document.createElement('div');
            fileItem.className = 'file-item';
            
            const fileInfo = document.createElement('div');
            fileInfo.className = 'file-info';
            
            const fileName = document.createElement('h4');
            fileName.textContent = file.name;
            
            const fileDetails = document.createElement('p');
            const size = formatFileSize(file.size);
            const date = new Date(file.modified).toLocaleDateString();
            fileDetails.textContent = `${size} • Modified ${date}`;
            
            fileInfo.appendChild(fileName);
            fileInfo.appendChild(fileDetails);
            
            const fileActions = document.createElement('div');
            fileActions.className = 'file-actions';
            
            const editBtn = document.createElement('button');
            editBtn.className = 'btn btn-primary';
            editBtn.textContent = '✏️ Edit';
            editBtn.onclick = () => editFile(repoName, file.name);
            
            const infoBtn = document.createElement('button');
            infoBtn.className = 'btn btn-secondary';
            infoBtn.textContent = 'ℹ️ Info';
            infoBtn.onclick = () => showFileInfo(repoName, file.name);
            
            const deleteBtn = document.createElement('button');
            deleteBtn.className = 'btn btn-danger';
            deleteBtn.textContent = '🗑️';
            deleteBtn.onclick = () => deleteFile(repoName, file.name);
            
            fileActions.appendChild(editBtn);
            fileActions.appendChild(infoBtn);
            fileActions.appendChild(deleteBtn);
            
            fileItem.appendChild(fileInfo);
            fileItem.appendChild(fileActions);
            fileList.appendChild(fileItem);
        });
    } catch (error) {
        console.error('Failed to load files:', error);
        showError('Failed to load repository files');
    }
}

// File Management
async function editFile(repoName, fileName) {
    try {
        const response = await fetch(`/api/repositories/${repoName}/files/${fileName}`);
        const result = await response.json();
        
        if (!result.success) {
            showError(result.message);
            return;
        }
        
        currentFile = { repo: repoName, name: fileName };
        
        hideAllPanels();
        document.getElementById('editorPanel').classList.remove('hidden');
        document.getElementById('editorTitle').textContent = `Editing: ${fileName}`;
        document.getElementById('codeEditor').value = result.content;
    } catch (error) {
        console.error('Failed to load file:', error);
        showError('Failed to load file');
    }
}

async function saveFile() {
    if (!currentFile) return;
    
    const content = document.getElementById('codeEditor').value;
    
    try {
        const response = await fetch(`/api/repositories/${currentFile.repo}/files/${currentFile.name}`, {
            method: 'PUT',
            headers: {
                'Content-Type': 'application/json',
            },
            body: JSON.stringify({ content })
        });
        
        const result = await response.json();
        
        if (result.success) {
            showSuccess('File saved successfully!');
            loadRepositoryFiles(currentFile.repo);
        } else {
            showError(result.message);
        }
    } catch (error) {
        console.error('Failed to save file:', error);
        showError('Failed to save file');
    }
}

async function deleteFile(repoName, fileName) {
    if (!confirm(`Are you sure you want to delete "${fileName}"?`)) return;
    
    try {
        const response = await fetch(`/api/repositories/${repoName}/files/${fileName}`, {
            method: 'DELETE'
        });
        
        const result = await response.json();
        
        if (result.success) {
            showSuccess('File deleted successfully!');
            loadRepositoryFiles(repoName);
            
            // Close editor if this file was being edited
            if (currentFile && currentFile.name === fileName) {
                closeEditor();
            }
        } else {
            showError(result.message);
        }
    } catch (error) {
        console.error('Failed to delete file:', error);
        showError('Failed to delete file');
    }
}

function closeEditor() {
    currentFile = null;
    hideAllPanels();
    
    if (currentRepo) {
        document.getElementById('repoPanel').classList.remove('hidden');
    } else {
        document.getElementById('welcomePanel').classList.remove('hidden');
    }
}

// Repository Creation
function showCreateRepo() {
    document.getElementById('createRepoModal').classList.remove('hidden');
    document.getElementById('repoName').focus();
}

function hideCreateRepo() {
    document.getElementById('createRepoModal').classList.add('hidden');
    document.getElementById('createRepoForm').reset();
}

document.getElementById('createRepoForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    
    const repoName = document.getElementById('repoName').value.trim();
    
    try {
        const response = await fetch('/api/repositories', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
            },
            body: JSON.stringify({ name: repoName })
        });
        
        const result = await response.json();
        
        if (result.success) {
            hideCreateRepo();
            showSuccess('Repository created successfully!');
            loadRepositories();
        } else {
            showError(result.message);
        }
    } catch (error) {
        console.error('Failed to create repository:', error);
        showError('Failed to create repository');
    }
});

// Repository Deletion
async function deleteRepository() {
    if (!currentRepo) return;
    
    const confirmText = prompt(`Type "${currentRepo}" to confirm deletion:`);
    if (confirmText !== currentRepo) {
        showError('Repository name does not match');
        return;
    }
    
    try {
        const response = await fetch(`/api/repositories/${currentRepo}`, {
            method: 'DELETE'
        });
        
        const result = await response.json();
        
        if (result.success) {
            showSuccess('Repository deleted successfully!');
            currentRepo = null;
            hideAllPanels();
            document.getElementById('welcomePanel').classList.remove('hidden');
            loadRepositories();
        } else {
            showError(result.message);
        }
    } catch (error) {
        console.error('Failed to delete repository:', error);
        showError('Failed to delete repository');
    }
}

// File Upload
function showUploadDialog() {
    if (!currentRepo) {
        showError('Please select a repository first');
        return;
    }
    document.getElementById('uploadModal').classList.remove('hidden');
}

function hideUploadDialog() {
    document.getElementById('uploadModal').classList.add('hidden');
    document.getElementById('uploadForm').reset();
}

document.getElementById('uploadForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    
    const fileInput = document.getElementById('scriptFile');
    const file = fileInput.files[0];
    
    if (!file) {
        showError('Please select a file');
        return;
    }
    
    const formData = new FormData();
    formData.append('file', file);
    formData.append('repository', currentRepo);
    
    try {
        const response = await fetch('/api/upload', {
            method: 'POST',
            body: formData
        });
        
        const result = await response.json();
        
        if (result.success) {
            hideUploadDialog();
            showSuccess('File uploaded successfully!');
            loadRepositoryFiles(currentRepo);
        } else {
            showError(result.message);
        }
    } catch (error) {
        console.error('Failed to upload file:', error);
        showError('Failed to upload file');
    }
});

// File Information
function showFileInfo(repoName = currentFile?.repo, fileName = currentFile?.name) {
    if (!repoName || !fileName) return;
    
    const baseUrl = window.location.origin;
    const loadstringUrl = `${baseUrl}/loadstring/${repoName}/${fileName}`;
    const rawUrl = `${baseUrl}/raw/${repoName}/${fileName}?key=U2VjdXJlQXV0aEtleQ`;
    
    const infoHtml = `
        <div class="file-info-content">
            <div class="info-section">
                <h4>📁 Repository</h4>
                <p>${repoName}</p>
            </div>
            
            <div class="info-section">
                <h4>📄 File Name</h4>
                <p>${fileName}</p>
            </div>
            
            <div class="info-section">
                <h4>🔗 Loadstring URL</h4>
                <p style="word-break: break-all; font-family: monospace; background: rgba(0,0,0,0.3); padding: 8px; border-radius: 4px;">${loadstringUrl}</p>
                <button class="btn btn-secondary" onclick="copyToClipboard('${loadstringUrl}')">📋 Copy Loadstring URL</button>
            </div>
            
            <div class="info-section">
                <h4>🔒 Raw URL (with key)</h4>
                <p style="word-break: break-all; font-family: monospace; background: rgba(0,0,0,0.3); padding: 8px; border-radius: 4px;">${rawUrl}</p>
                <button class="btn btn-secondary" onclick="copyToClipboard('${rawUrl}')">📋 Copy Raw URL</button>
            </div>
            
            <div class="info-section">
                <h4>🎮 Roblox Usage</h4>
                <pre style="background: rgba(0,0,0,0.3); padding: 12px; border-radius: 4px; font-size: 12px; color: #ccc;">loadstring(game:HttpGet("${loadstringUrl}"))()</pre>
                <button class="btn btn-secondary" onclick="copyToClipboard('loadstring(game:HttpGet(&quot;${loadstringUrl}&quot;))()')">📋 Copy Roblox Code</button>
            </div>
        </div>
    `;
    
    document.getElementById('scriptInfo').innerHTML = infoHtml;
    document.getElementById('infoModal').classList.remove('hidden');
}

function hideInfoModal() {
    document.getElementById('infoModal').classList.add('hidden');
}

// Utility Functions
function hideAllPanels() {
    document.getElementById('welcomePanel').classList.add('hidden');
    document.getElementById('repoPanel').classList.add('hidden');
    document.getElementById('editorPanel').classList.add('hidden');
    document.getElementById('settingsPanel').classList.add('hidden');
}

function formatFileSize(bytes) {
    if (bytes === 0) return '0 Bytes';
    const k = 1024;
    const sizes = ['Bytes', 'KB', 'MB', 'GB'];
    const i = Math.floor(Math.log(bytes) / Math.log(k));
    return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i];
}

function copyToClipboard(text) {
    navigator.clipboard.writeText(text).then(() => {
        showSuccess('Copied to clipboard!');
    }).catch(() => {
        showError('Failed to copy to clipboard');
    });
}

function showSuccess(message) {
    showNotification(message, 'success');
}

function showError(message) {
    showNotification(message, 'error');
}

function showNotification(message, type) {
    // Remove existing notifications
    const existing = document.querySelector('.notification');
    if (existing) {
        existing.remove();
    }
    
    const notification = document.createElement('div');
    notification.className = `notification notification-${type}`;
    notification.textContent = message;
    
    notification.style.cssText = `
        position: fixed;
        top: 20px;
        right: 20px;
        padding: 12px 20px;
        border-radius: 8px;
        color: white;
        z-index: 1001;
        animation: slideIn 0.3s ease;
        ${type === 'success' ? 'background: rgba(0, 255, 0, 0.1); border: 1px solid rgba(0, 255, 0, 0.3);' : 'background: rgba(255, 0, 0, 0.1); border: 1px solid rgba(255, 0, 0, 0.3);'}
    `;
    
    document.body.appendChild(notification);
    
    setTimeout(() => {
        notification.style.animation = 'slideOut 0.3s ease';
        setTimeout(() => {
            if (notification.parentNode) {
                notification.remove();
            }
        }, 300);
    }, 3000);
}

// Add CSS for animations
const style = document.createElement('style');
style.textContent = `
    @keyframes slideIn {
        from { transform: translateX(100%); opacity: 0; }
        to { transform: translateX(0); opacity: 1; }
    }
    
    @keyframes slideOut {
        from { transform: translateX(0); opacity: 1; }
        to { transform: translateX(100%); opacity: 0; }
    }
    
    .info-section {
        margin-bottom: 20px;
        padding-bottom: 16px;
        border-bottom: 1px solid rgba(255, 255, 255, 0.1);
    }
    
    .info-section:last-child {
        border-bottom: none;
    }
    
    .info-section h4 {
        margin-bottom: 8px;
        color: #ffffff;
    }
    
    .info-section p {
        margin-bottom: 8px;
        color: #cccccc;
    }
    
    .info-section pre {
        margin-bottom: 8px;
        white-space: pre-wrap;
        word-wrap: break-word;
    }
`;
document.head.appendChild(style);

// Settings Management
let currentSettings = null;
let autoRefreshInterval = null;
let isAutoRefreshEnabled = true;

async function showSettings() {
    try {
        hideAllPanels();
        
        // Load current settings
        const response = await fetch('/api/system/settings');
        if (response.ok) {
            const data = await response.json();
            currentSettings = data.settings;
            updateSettingsUI();
            loadSystemStats();
            
            // Start auto-refresh if enabled
            if (isAutoRefreshEnabled) {
                startAutoRefresh();
            }
        } else {
            throw new Error('Failed to load settings');
        }
        
        document.getElementById('settingsPanel').classList.remove('hidden');
    } catch (error) {
        console.error('Error loading settings:', error);
        showError('Failed to load system settings');
    }
}

function closeSettings() {
    hideAllPanels();
    stopAutoRefresh();
    document.getElementById('welcomePanel').classList.remove('hidden');
}

function updateSettingsUI() {
    if (!currentSettings) return;
    
    const keyUpdateToggle = document.getElementById('keyUpdateToggle');
    const statusIndicator = document.querySelector('.status-indicator');
    const statusText = document.querySelector('.status-text');
    
    keyUpdateToggle.checked = currentSettings.keyUpdateMode;
    
    if (currentSettings.keyUpdateMode) {
        statusIndicator.classList.add('disabled');
        statusText.textContent = 'Key generation is currently DISABLED (Keys Off Updating)';
    } else {
        statusIndicator.classList.remove('disabled');
        statusText.textContent = 'Key generation is currently enabled';
    }
    
    // Update other toggles based on extended settings
    document.getElementById('maintenanceModeToggle').checked = currentSettings.maintenanceMode || false;
    document.getElementById('logRequestsToggle').checked = currentSettings.logRequests || false;
    document.getElementById('poolSizeInput').value = currentSettings.poolSize || 25;
    document.getElementById('keyExpiryInput').value = (currentSettings.keyExpiry || 8 * 60 * 60 * 1000) / (60 * 60 * 1000);
}

async function loadSystemStats() {
    try {
        const response = await fetch('/api/key-status?detailed=true');
        if (response.ok) {
            const data = await response.json();
            updateStatsDisplay(data);
        }
    } catch (error) {
        console.error('Error loading system stats:', error);
    }
}

function updateStatsDisplay(data) {
    document.getElementById('activeKeysCount').textContent = data.system.activeKeys || '0';
    document.getElementById('totalGeneratedCount').textContent = data.system.totalGenerated || '0';
    document.getElementById('expiredKeysCount').textContent = data.system.expiredKeys || '0';
    document.getElementById('avgUsageCount').textContent = data.usage.averageUsage || '0';
}

function startAutoRefresh() {
    if (autoRefreshInterval) return;
    
    autoRefreshInterval = setInterval(() => {
        if (document.getElementById('settingsPanel').classList.contains('hidden')) {
            stopAutoRefresh();
            return;
        }
        loadSystemStats();
    }, 30000); // Refresh every 30 seconds
}

function stopAutoRefresh() {
    if (autoRefreshInterval) {
        clearInterval(autoRefreshInterval);
        autoRefreshInterval = null;
    }
}

function toggleAutoRefresh() {
    const toggle = document.getElementById('autoRefreshToggle');
    isAutoRefreshEnabled = toggle.checked;
    
    if (isAutoRefreshEnabled) {
        startAutoRefresh();
        showSuccess('Auto-refresh enabled');
    } else {
        stopAutoRefresh();
        showSuccess('Auto-refresh disabled');
    }
}

async function toggleKeyUpdate() {
    try {
        const keyUpdateToggle = document.getElementById('keyUpdateToggle');
        const newMode = keyUpdateToggle.checked;
        
        const response = await fetch('/api/system/settings', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                keyUpdateMode: newMode
            })
        });
        
        if (response.ok) {
            const data = await response.json();
            currentSettings = data.settings;
            updateSettingsUI();
            showSuccess(data.message);
            
            console.log(`Settings updated: Key update mode = ${newMode}`);
        } else {
            const errorData = await response.json();
            throw new Error(errorData.message || 'Failed to update settings');
        }
    } catch (error) {
        console.error('Error updating settings:', error);
        showError('Failed to update key setting: ' + error.message);
        
        // Revert toggle state on error
        if (currentSettings) {
            document.getElementById('keyUpdateToggle').checked = currentSettings.keyUpdateMode;
        }
    }
}

async function toggleMaintenanceMode() {
    try {
        const toggle = document.getElementById('maintenanceModeToggle');
        const newMode = toggle.checked;
        
        const response = await fetch('/api/system/settings', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                maintenanceMode: newMode
            })
        });
        
        if (response.ok) {
            const data = await response.json();
            currentSettings = data.settings;
            showSuccess(`Maintenance mode ${newMode ? 'enabled' : 'disabled'}`);
        } else {
            throw new Error('Failed to update maintenance mode');
        }
    } catch (error) {
        console.error('Error updating maintenance mode:', error);
        showError('Failed to update maintenance mode');
        document.getElementById('maintenanceModeToggle').checked = currentSettings?.maintenanceMode || false;
    }
}

async function toggleRequestLogging() {
    try {
        const toggle = document.getElementById('logRequestsToggle');
        const newMode = toggle.checked;
        
        const response = await fetch('/api/system/settings', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                logRequests: newMode
            })
        });
        
        if (response.ok) {
            const data = await response.json();
            currentSettings = data.settings;
            showSuccess(`Request logging ${newMode ? 'enabled' : 'disabled'}`);
        } else {
            throw new Error('Failed to update request logging');
        }
    } catch (error) {
        console.error('Error updating request logging:', error);
        showError('Failed to update request logging');
        document.getElementById('logRequestsToggle').checked = currentSettings?.logRequests || false;
    }
}

async function forceRotateKeys() {
    if (!confirm('Are you sure you want to force rotate ALL active keys? This will invalidate all current keys and generate new ones.')) {
        return;
    }
    
    try {
        const response = await fetch('/api/admin/rotate-keys', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                forceRotation: true
            })
        });
        
        if (response.ok) {
            const data = await response.json();
            showSuccess(`Force rotation completed: ${data.newKeysCount} new keys generated`);
            loadSystemStats();
        } else {
            throw new Error('Failed to force rotate keys');
        }
    } catch (error) {
        console.error('Error force rotating keys:', error);
        showError('Failed to force rotate keys');
    }
}

async function showKeyStats() {
    try {
        const response = await fetch('/api/key-status?detailed=true');
        if (response.ok) {
            const data = await response.json();
            
            const statsWindow = window.open('', '_blank', 'width=800,height=600');
            statsWindow.document.write(`
                <html>
                <head>
                    <title>Key Statistics - DUNE Hub</title>
                    <style>
                        body { font-family: 'Inter', sans-serif; background: #0f0f17; color: #fff; padding: 20px; }
                        .stat-section { margin-bottom: 30px; background: rgba(30,30,35,0.8); padding: 20px; border-radius: 12px; }
                        .stat-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 15px; }
                        .stat-item { padding: 15px; background: rgba(138,43,226,0.1); border-radius: 8px; }
                        .stat-value { font-size: 1.5rem; font-weight: bold; color: #8a2be2; }
                        .key-details { max-height: 400px; overflow-y: auto; }
                        .key-item { padding: 10px; margin: 5px 0; background: rgba(20,20,25,0.8); border-radius: 6px; }
                    </style>
                </head>
                <body>
                    <h1>🔑 Key Statistics Dashboard</h1>
                    
                    <div class="stat-section">
                        <h2>System Overview</h2>
                        <div class="stat-grid">
                            <div class="stat-item">
                                <div class="stat-value">${data.system.activeKeys}</div>
                                <div>Active Keys</div>
                            </div>
                            <div class="stat-item">
                                <div class="stat-value">${data.system.expiredKeys}</div>
                                <div>Expired Keys</div>
                            </div>
                            <div class="stat-item">
                                <div class="stat-value">${data.system.totalGenerated}</div>
                                <div>Total Generated</div>
                            </div>
                            <div class="stat-item">
                                <div class="stat-value">${data.usage.averageUsage}</div>
                                <div>Average Usage</div>
                            </div>
                        </div>
                    </div>
                    
                    <div class="stat-section">
                        <h2>Tier Distribution</h2>
                        <div class="stat-grid">
                            ${Object.entries(data.tiers || {}).map(([tier, count]) => `
                                <div class="stat-item">
                                    <div class="stat-value">${count}</div>
                                    <div>${tier} Tier</div>
                                </div>
                            `).join('')}
                        </div>
                    </div>
                    
                    ${data.detailed ? `
                    <div class="stat-section">
                        <h2>Key Details</h2>
                        <div class="key-details">
                            ${data.detailed.keyDetails.map(key => `
                                <div class="key-item">
                                    <strong>ID:</strong> ${key.id} | 
                                    <strong>Tier:</strong> ${key.tier} | 
                                    <strong>Usage:</strong> ${key.usageCount}/${key.maxUses} | 
                                    <strong>Time Left:</strong> ${Math.round(key.timeRemaining / (60 * 1000))}m |
                                    <strong>IPs:</strong> ${key.uniqueIPs}
                                </div>
                            `).join('')}
                        </div>
                    </div>
                    ` : ''}
                </body>
                </html>
            `);
        } else {
            throw new Error('Failed to load key statistics');
        }
    } catch (error) {
        console.error('Error loading key stats:', error);
        showError('Failed to load key statistics');
    }
}

async function clearExpiredKeys() {
    if (!confirm('Are you sure you want to clear all expired keys from memory?')) {
        return;
    }
    
    try {
        const response = await fetch('/api/admin/cleanup-keys', {
            method: 'POST'
        });
        
        if (response.ok) {
            const data = await response.json();
            showSuccess(`Cleaned ${data.cleanedCount || 0} expired keys`);
            loadSystemStats();
        } else {
            throw new Error('Failed to clear expired keys');
        }
    } catch (error) {
        console.error('Error clearing expired keys:', error);
        showError('Failed to clear expired keys');
    }
}

async function viewAccessLogs() {
    try {
        const response = await fetch('/api/admin/access-logs');
        if (response.ok) {
            const data = await response.json();
            
            const logsWindow = window.open('', '_blank', 'width=1000,height=700');
            logsWindow.document.write(`
                <html>
                <head>
                    <title>Access Logs - DUNE Hub</title>
                    <style>
                        body { font-family: 'Courier New', monospace; background: #0f0f17; color: #fff; padding: 20px; }
                        .log-entry { padding: 8px; margin: 2px 0; background: rgba(30,30,35,0.8); border-radius: 4px; font-size: 0.9rem; }
                        .timestamp { color: #8a2be2; }
                        .ip { color: #22c55e; }
                        .endpoint { color: #f59e0b; }
                        .status-200 { color: #22c55e; }
                        .status-400 { color: #f59e0b; }
                        .status-500 { color: #ef4444; }
                    </style>
                </head>
                <body>
                    <h1>📋 Access Logs</h1>
                    <div id="logs">
                        ${(data.logs || []).map(log => `
                            <div class="log-entry">
                                <span class="timestamp">[${new Date(log.timestamp).toLocaleString()}]</span>
                                <span class="ip">${log.ip}</span>
                                <span class="endpoint">${log.method} ${log.endpoint}</span>
                                <span class="status-${log.status.toString().substring(0,1)}00">${log.status}</span>
                                ${log.userAgent ? `- ${log.userAgent.substring(0, 50)}...` : ''}
                            </div>
                        `).join('')}
                    </div>
                </body>
                </html>
            `);
        } else {
            throw new Error('Failed to load access logs');
        }
    } catch (error) {
        console.error('Error loading access logs:', error);
        showError('Failed to load access logs');
    }
}

async function viewActiveUsers() {
    try {
        const response = await fetch('/api/admin/active-users');
        if (response.ok) {
            const data = await response.json();
            
            const usersWindow = window.open('', '_blank', 'width=600,height=500');
            usersWindow.document.write(`
                <html>
                <head>
                    <title>Active Users - DUNE Hub</title>
                    <style>
                        body { font-family: 'Inter', sans-serif; background: #0f0f17; color: #fff; padding: 20px; }
                        .user-item { padding: 15px; margin: 10px 0; background: rgba(30,30,35,0.8); border-radius: 8px; }
                        .user-ip { color: #8a2be2; font-weight: bold; }
                        .user-activity { color: #a1a1aa; font-size: 0.9rem; }
                    </style>
                </head>
                <body>
                    <h1>👥 Active Users</h1>
                    <div>
                        ${(data.users || []).map(user => `
                            <div class="user-item">
                                <div class="user-ip">${user.ip}</div>
                                <div class="user-activity">
                                    Last Activity: ${new Date(user.lastActivity).toLocaleString()}<br>
                                    Requests: ${user.requestCount}<br>
                                    User Agent: ${user.userAgent?.substring(0, 60)}...
                                </div>
                            </div>
                        `).join('')}
                    </div>
                </body>
                </html>
            `);
        } else {
            throw new Error('Failed to load active users');
        }
    } catch (error) {
        console.error('Error loading active users:', error);
        showError('Failed to load active users');
    }
}

async function applyPoolSize() {
    const poolSize = parseInt(document.getElementById('poolSizeInput').value);
    if (poolSize < 1 || poolSize > 100) {
        showError('Pool size must be between 1 and 100');
        return;
    }
    
    try {
        const response = await fetch('/api/system/settings', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                poolSize: poolSize
            })
        });
        
        if (response.ok) {
            showSuccess(`Pool size updated to ${poolSize}`);
            loadSystemStats();
        } else {
            throw new Error('Failed to update pool size');
        }
    } catch (error) {
        console.error('Error updating pool size:', error);
        showError('Failed to update pool size');
    }
}

async function applyKeyExpiry() {
    const expiryHours = parseInt(document.getElementById('keyExpiryInput').value);
    if (expiryHours < 1 || expiryHours > 24) {
        showError('Key expiry must be between 1 and 24 hours');
        return;
    }
    
    try {
        const response = await fetch('/api/system/settings', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                keyExpiry: expiryHours * 60 * 60 * 1000 // Convert to milliseconds
            })
        });
        
        if (response.ok) {
            showSuccess(`Key expiry updated to ${expiryHours} hours`);
        } else {
            throw new Error('Failed to update key expiry');
        }
    } catch (error) {
        console.error('Error updating key expiry:', error);
        showError('Failed to update key expiry');
    }
}

async function emergencyShutdown() {
    if (!confirm('⚠️ EMERGENCY SHUTDOWN ⚠️\n\nThis will immediately stop all key generation and script access. Are you absolutely sure?')) {
        return;
    }
    
    if (!confirm('This action cannot be undone easily. Type "SHUTDOWN" in the next prompt to confirm.')) {
        return;
    }
    
    const confirmation = prompt('Type "SHUTDOWN" to confirm emergency shutdown:');
    if (confirmation !== 'SHUTDOWN') {
        showError('Emergency shutdown cancelled - incorrect confirmation');
        return;
    }
    
    try {
        const response = await fetch('/api/admin/emergency-shutdown', {
            method: 'POST'
        });
        
        if (response.ok) {
            showSuccess('Emergency shutdown activated');
            // Redirect to a shutdown page or disable interface
            setTimeout(() => {
                window.location.href = '/login';
            }, 2000);
        } else {
            throw new Error('Failed to activate emergency shutdown');
        }
    } catch (error) {
        console.error('Error activating emergency shutdown:', error);
        showError('Failed to activate emergency shutdown');
    }
}

async function clearAllKeys() {
    if (!confirm('⚠️ DANGER ⚠️\n\nThis will DELETE ALL KEYS (active and expired). This action is irreversible!')) {
        return;
    }
    
    const confirmation = prompt('Type "DELETE ALL KEYS" to confirm:');
    if (confirmation !== 'DELETE ALL KEYS') {
        showError('Operation cancelled - incorrect confirmation');
        return;
    }
    
    try {
        const response = await fetch('/api/admin/clear-all-keys', {
            method: 'POST'
        });
        
        if (response.ok) {
            const data = await response.json();
            showSuccess(`All keys cleared. ${data.deletedCount} keys were removed.`);
            loadSystemStats();
        } else {
            throw new Error('Failed to clear all keys');
        }
    } catch (error) {
        console.error('Error clearing all keys:', error);
        showError('Failed to clear all keys');
    }
}

async function resetSystem() {
    if (!confirm('⚠️ SYSTEM RESET ⚠️\n\nThis will reset all settings to default and regenerate the key pool. Continue?')) {
        return;
    }
    
    try {
        const response = await fetch('/api/admin/reset-system', {
            method: 'POST'
        });
        
        if (response.ok) {
            showSuccess('System reset completed successfully');
            // Reload settings
            setTimeout(() => {
                window.location.reload();
            }, 2000);
        } else {
            throw new Error('Failed to reset system');
        }
    } catch (error) {
        console.error('Error resetting system:', error);
        showError('Failed to reset system');
    }
}
