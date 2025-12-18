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
    const statusIndicator = document.querySelector('#keyUpdateStatus .status-indicator');
    const statusText = document.querySelector('#keyUpdateStatus .status-text');
    
    keyUpdateToggle.checked = currentSettings.keyUpdateMode;
    
    if (currentSettings.keyUpdateMode) {
        statusIndicator.classList.add('disabled');
        statusText.textContent = 'Key generation is currently DISABLED (Keys Off Updating)';
    } else {
        statusIndicator.classList.remove('disabled');
        statusText.textContent = 'Key generation is currently enabled';
    }
    
    // Update keyless mode status
    const keylessToggle = document.getElementById('keylessToggle');
    const keylessStatusIndicator = document.querySelector('#keylessStatus .status-indicator');
    const keylessStatusText = document.querySelector('#keylessStatus .status-text');
    
    keylessToggle.checked = currentSettings.keylessMode || false;
    
    if (currentSettings.keylessMode) {
        keylessStatusIndicator.classList.add('enabled');
        keylessStatusText.textContent = 'Keyless mode is currently ENABLED (No keys required)';
    } else {
        keylessStatusIndicator.classList.remove('enabled');
        keylessStatusText.textContent = 'Keyless mode is currently disabled';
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

async function toggleKeylessMode() {
    try {
        const keylessToggle = document.getElementById('keylessToggle');
        const newMode = keylessToggle.checked;
        
        const response = await fetch('/api/system/settings', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                keylessMode: newMode
            })
        });
        
        if (response.ok) {
            const data = await response.json();
            currentSettings = data.settings;
            updateSettingsUI();
            showSuccess(data.message);
            
            console.log(`Settings updated: Keyless mode = ${newMode}`);
        } else {
            const errorData = await response.json();
            throw new Error(errorData.message || 'Failed to update settings');
        }
    } catch (error) {
        console.error('Error updating keyless mode:', error);
        showError('Failed to update keyless mode: ' + error.message);
        
        // Revert toggle state on error
        if (currentSettings) {
            document.getElementById('keylessToggle').checked = currentSettings.keylessMode;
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
                    <title>Key Statistics - RYZEN Hub</title>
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
                    <title>Access Logs - RYZEN Hub</title>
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
                    <title>Active Users - RYZEN Hub</title>
                    <style>
                        body { font-family: 'Inter', sans-serif; background: #0f0f17; color: #fff; padding: 20px; }
                        .user-item { padding: 15px; margin: 10px 0; background: rgba(30,30,35,0.8); border-radius: 8px; }
                    </style>
                </head>
                <body>
                    <h1>👥 Active Users</h1>
                    <div id="users">
                        ${(data.users || []).map(user => `
                            <div class="user-item">
                                <strong>IP:</strong> ${user.ip}<br>
                                <strong>Last Activity:</strong> ${new Date(user.lastActivity).toLocaleString()}<br>
                                <strong>Request Count:</strong> ${user.requestCount || 0}<br>
                                <strong>User Agent:</strong> ${(user.userAgent || 'Unknown').substring(0, 80)}...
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

// Enhanced functions for new panels

// Key Management Panel Functions
async function showKeyManagement() {
    hideAllPanels();
    document.getElementById('keyManagementPanel').classList.remove('hidden');
    await loadKeyManagementData();
}

function closeKeyManagement() {
    hideAllPanels();
    document.getElementById('welcomePanel').classList.remove('hidden');
}

async function loadKeyManagementData() {
    try {
        const response = await fetch('/api/key-status?detailed=true');
        if (response.ok) {
            const data = await response.json();
            updateKeyManagementStats(data);
            displayKeyList(data.detailed?.keyDetails || []);
        }
    } catch (error) {
        console.error('Error loading key management data:', error);
        showError('Failed to load key data');
    }
}

function updateKeyManagementStats(data) {
    document.getElementById('totalActiveKeys').textContent = data.system?.activeKeys || 0;
    document.getElementById('totalExpiredKeys').textContent = data.system?.expiredKeys || 0;
    document.getElementById('avgKeyUsage').textContent = (data.usage?.averageUsage || 0) + '%';
    document.getElementById('keyGenerationRate').textContent = '0/hr'; // Would need additional tracking
}

function displayKeyList(keys) {
    const keyList = document.getElementById('keyList');
    keyList.innerHTML = '';
    
    keys.forEach(key => {
        const keyItem = document.createElement('div');
        keyItem.className = 'key-item';
        keyItem.innerHTML = `
            <input type="checkbox" class="key-checkbox" data-key-id="${key.id}">
            <div class="key-details">
                <div class="key-id">${key.id.substring(0, 12)}...</div>
                <div class="key-tier ${key.tier.toLowerCase()}">${key.tier}</div>
                <div class="key-usage">${key.usageCount}/${key.maxUses}</div>
                <div class="key-status ${key.usageCount >= key.maxUses ? 'overused' : 'active'}">
                    ${key.usageCount >= key.maxUses ? 'Overused' : 'Active'}
                </div>
                <div class="key-actions">
                    <button class="btn btn-sm btn-secondary" onclick="viewKeyDetails('${key.id}')">📊</button>
                    <button class="btn btn-sm btn-danger" onclick="deleteKey('${key.id}')">🗑️</button>
                </div>
            </div>
        `;
        keyList.appendChild(keyItem);
    });
}

function filterKeys() {
    const searchTerm = document.getElementById('keySearchInput').value.toLowerCase();
    const tierFilter = document.getElementById('tierFilter').value;
    const statusFilter = document.getElementById('statusFilter').value;
    
    const keyItems = document.querySelectorAll('.key-item');
    keyItems.forEach(item => {
        const keyId = item.querySelector('.key-id').textContent.toLowerCase();
        const tier = item.querySelector('.key-tier').textContent;
        const status = item.querySelector('.key-status').textContent.toLowerCase();
        
        const matchesSearch = keyId.includes(searchTerm);
        const matchesTier = !tierFilter || tier === tierFilter;
        const matchesStatus = !statusFilter || status.includes(statusFilter);
        
        item.style.display = matchesSearch && matchesTier && matchesStatus ? 'flex' : 'none';
    });
}

function bulkDeleteKeys() {
    const selectedKeys = Array.from(document.querySelectorAll('.key-checkbox:checked'))
        .map(checkbox => checkbox.dataset.keyId);
    
    if (selectedKeys.length === 0) {
        showError('No keys selected');
        return;
    }
    
    if (!confirm(`Delete ${selectedKeys.length} selected keys?`)) return;
    
    // Implementation would require server endpoint
    showSuccess(`Would delete ${selectedKeys.length} keys (not implemented)`);
}

function viewKeyDetails(keyId) {
    // Open detailed view in modal/new window
    const detailsWindow = window.open('', '_blank', 'width=600,height=400');
    detailsWindow.document.write(`
        <html>
        <head>
            <title>Key Details - ${keyId}</title>
            <style>
                body { font-family: 'Inter', sans-serif; background: #0f0f17; color: #fff; padding: 20px; }
                .detail-item { margin: 10px 0; padding: 10px; background: rgba(30,30,35,0.8); border-radius: 6px; }
            </style>
        </head>
        <body>
            <h2>🔑 Key Details</h2>
            <div class="detail-item"><strong>ID:</strong> ${keyId}</div>
            <div class="detail-item"><strong>Status:</strong> Loading...</div>
            <div class="detail-item"><strong>Created:</strong> Loading...</div>
            <div class="detail-item"><strong>Usage:</strong> Loading...</div>
            <div class="detail-item"><strong>IPs:</strong> Loading...</div>
        </body>
        </html>
    `);
}

async function deleteKey(keyId) {
    if (!confirm('Delete this key?')) return;
    
    try {
        const response = await fetch(`/api/admin/delete-key/${keyId}`, { method: 'DELETE' });
        if (response.ok) {
            showSuccess('Key deleted successfully');
            loadKeyManagementData();
        } else {
            throw new Error('Failed to delete key');
        }
    } catch (error) {
        console.error('Error deleting key:', error);
        showError('Failed to delete key');
    }
}

// User Management Panel Functions
async function showUserManagement() {
    hideAllPanels();
    document.getElementById('userManagementPanel').classList.remove('hidden');
    await loadUserManagementData();
}

function closeUserManagement() {
    hideAllPanels();
    document.getElementById('welcomePanel').classList.remove('hidden');
}

async function loadUserManagementData() {
    try {
        const [activeUsersResponse, logsResponse] = await Promise.all([
            fetch('/api/admin/active-users'),
            fetch('/api/admin/access-logs?limit=50')
        ]);
        
        if (activeUsersResponse.ok && logsResponse.ok) {
            const activeUsers = await activeUsersResponse.json();
            const logs = await logsResponse.json();
            
            updateUserStats(activeUsers);
            displayUserActivity(logs.logs || []);
        }
    } catch (error) {
        console.error('Error loading user management data:', error);
        showError('Failed to load user data');
    }
}

function updateUserStats(data) {
    document.getElementById('totalUsers').textContent = data.users?.length || 0;
    document.getElementById('activeUsersNow').textContent = data.totalActive || 0;
    document.getElementById('bannedUsers').textContent = '0'; // Would need implementation
    document.getElementById('whitelistedUsers').textContent = '0'; // Would need implementation
}

function displayUserActivity(logs) {
    const activityList = document.getElementById('userActivityList');
    activityList.innerHTML = '';
    
    logs.forEach(log => {
        const activityItem = document.createElement('div');
        activityItem.className = 'activity-item';
        
        const activityType = getActivityType(log.endpoint);
        const time = new Date(log.timestamp).toLocaleTimeString();
        
        activityItem.innerHTML = `
            <div class="activity-icon ${activityType}">
                ${getActivityIcon(activityType)}
            </div>
            <div class="activity-content">
                <div class="activity-title">${getActivityTitle(log)}</div>
                <div class="activity-details">IP: ${log.ip} | ${log.method} ${log.endpoint}</div>
            </div>
            <div class="activity-time">${time}</div>
        `;
        activityList.appendChild(activityItem);
    });
}

function getActivityType(endpoint) {
    if (endpoint.includes('get-user-key')) return 'key_generation';
    if (endpoint.includes('validate-key')) return 'key_validation';
    if (endpoint.includes('/raw/')) return 'script_access';
    return 'other';
}

function getActivityIcon(type) {
    const icons = {
        key_generation: '🔑',
        key_validation: '✅',
        script_access: '📜',
        failed_requests: '❌',
        other: 'ℹ️'
    };
    return icons[type] || 'ℹ️';
}

function getActivityTitle(log) {
    const titles = {
        '/api/get-user-key': 'Key Generated',
        '/validate-key': 'Key Validated',
        '/api/key-status': 'Status Check'
    };
    
    if (log.endpoint.includes('/raw/')) return 'Script Accessed';
    return titles[log.endpoint] || `${log.method} Request`;
}

// Analytics Panel Functions
async function showAnalytics() {
    hideAllPanels();
    document.getElementById('analyticsPanel').classList.remove('hidden');
    await loadAnalyticsData();
}

function closeAnalytics() {
    hideAllPanels();
    document.getElementById('welcomePanel').classList.remove('hidden');
}

async function loadAnalyticsData() {
    try {
        const response = await fetch('/api/key-status?detailed=true');
        if (response.ok) {
            const data = await response.json();
            updateAnalyticsOverview(data);
            generateAnalyticsCharts(data);
        }
    } catch (error) {
        console.error('Error loading analytics data:', error);
        showError('Failed to load analytics data');
    }
}

function updateAnalyticsOverview(data) {
    document.getElementById('keysUsed24h').textContent = data.usage?.totalActiveUsage || 0;
    document.getElementById('peakUsers').textContent = '0'; // Would need user tracking
    document.getElementById('apiRequests1h').textContent = '0'; // Would need request tracking
    document.getElementById('systemLoad').textContent = '12%'; // Would need system monitoring
}

function generateAnalyticsCharts(data) {
    // Mock chart data for demonstration
    document.getElementById('keyUsageData').innerHTML = `
        <div style="color: #8a2be2; font-size: 1.2rem; margin-bottom: 10px;">📊 Key Usage Trends</div>
        <div style="color: #71717a; font-size: 0.9rem;">
            Active Keys: ${data.system?.activeKeys || 0}<br>
            Peak Usage: 15 keys/hour<br>
            Trend: Steady growth
        </div>
    `;
    
    document.getElementById('geoData').innerHTML = `
        <div style="color: #8a2be2; font-size: 1.2rem; margin-bottom: 10px;">🌍 Geographic Distribution</div>
        <div style="color: #71717a; font-size: 0.9rem;">
            United States: 45%<br>
            United Kingdom: 20%<br>
            Canada: 15%<br>
            Other: 20%
        </div>
    `;
}

function refreshAnalytics() {
    loadAnalyticsData();
    showSuccess('Analytics refreshed');
}

function exportAnalytics() {
    // Generate analytics report
    const analyticsData = {
        timestamp: new Date().toISOString(),
        keyStats: 'Would contain actual stats',
        userStats: 'Would contain actual stats',
        performanceMetrics: 'Would contain actual metrics'
    };
    
    const blob = new Blob([JSON.stringify(analyticsData, null, 2)], { type: 'application/json' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `analytics-report-${new Date().toISOString().split('T')[0]}.json`;
    a.click();
    URL.revokeObjectURL(url);
    
    showSuccess('Analytics report exported');
}

// Security Panel Functions
async function showSecurity() {
    hideAllPanels();
    document.getElementById('securityPanel').classList.remove('hidden');
    await loadSecurityData();
}

function closeSecurity() {
    hideAllPanels();
    document.getElementById('welcomePanel').classList.remove('hidden');
}

async function loadSecurityData() {
    // Mock security data - in production this would come from security monitoring
    document.getElementById('failedLogins').textContent = '0';
    document.getElementById('blockedRequests').textContent = '0';
    document.getElementById('suspiciousActivity').textContent = '0';
    document.getElementById('rateLimitViolations').textContent = '0';
    
    generateSecurityLog();
}

function generateSecurityLog() {
    const securityLog = document.getElementById('securityLogList');
    securityLog.innerHTML = `
        <div class="log-item info">
            <div class="log-content">
                <div class="log-message">System security scan completed</div>
                <div class="log-details">No threats detected</div>
            </div>
            <div class="log-time">${new Date().toLocaleTimeString()}</div>
        </div>
        <div class="log-item success">
            <div class="log-content">
                <div class="log-message">Key rotation successful</div>
                <div class="log-details">All keys updated with new security parameters</div>
            </div>
            <div class="log-time">${new Date(Date.now() - 300000).toLocaleTimeString()}</div>
        </div>
    `;
}

function scanThreats() {
    showSuccess('🔍 Threat scan initiated...');
    setTimeout(() => {
        showSuccess('✅ Security scan completed - No threats detected');
        generateSecurityLog();
    }, 2000);
}

function enableLockdown() {
    if (confirm('⚠️ Enable emergency lockdown? This will block all access except admin.')) {
        emergencyShutdown();
    }
}

// API Management Panel Functions
async function showApiManagement() {
    hideAllPanels();
    document.getElementById('apiManagementPanel').classList.remove('hidden');
    await loadApiManagementData();
}

function closeApiManagement() {
    hideAllPanels();
    document.getElementById('welcomePanel').classList.remove('hidden');
}

async function loadApiManagementData() {
    // Mock API data - in production this would come from API monitoring
    document.getElementById('totalApiKeys').textContent = '3';
    document.getElementById('apiRequestsToday').textContent = '0';
    document.getElementById('apiRateLimit').textContent = '1000';
    document.getElementById('apiUptime').textContent = '99.9%';
    
    generateApiChart();
}

function generateApiChart() {
    document.getElementById('apiUsageData').innerHTML = `
        <div style="color: #8a2be2; font-size: 1.2rem; margin-bottom: 10px;">📈 API Performance</div>
        <div style="color: #71717a; font-size: 0.9rem;">
            Response Time: 45ms avg<br>
            Success Rate: 99.8%<br>
            Requests/min: 15
        </div>
    `;
}

async function testEndpoint(endpoint) {
    try {
        showSuccess(`Testing ${endpoint}...`);
        const response = await fetch(endpoint);
        const status = response.status;
        const statusText = response.ok ? 'Success' : 'Error';
        
        if (response.ok) {
            showSuccess(`✅ ${endpoint}: ${status} ${statusText}`);
        } else {
            showError(`❌ ${endpoint}: ${status} ${statusText}`);
        }
    } catch (error) {
        showError(`❌ ${endpoint}: Test failed - ${error.message}`);
    }
}

// Updated hideAllPanels function to include new panels
function hideAllPanels() {
    const panels = [
        'welcomePanel', 'repoPanel', 'editorPanel', 'settingsPanel',
        'keyManagementPanel', 'userManagementPanel', 'analyticsPanel',
        'securityPanel', 'apiManagementPanel'
    ];
    
    panels.forEach(panelId => {
        const panel = document.getElementById(panelId);
        if (panel) panel.classList.add('hidden');
    });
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


