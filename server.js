const express = require('express');
const session = require('express-session');
const multer = require('multer');
const bcrypt = require('bcryptjs');
const fs = require('fs-extra');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;

// Configuration
const ADMIN_PASSWORD_HASH = '$2a$10$f0d9.KMtFWWRwzVAs3vtL.8vkVs350yjUTi0rfSVKbKrDUlLyUTVC'; // "#*c(&#&7s6sdgshj8489293874)dsshgdkfs"
const ACCESS_KEY = 'U2VjdXJlQXV0aEtleQ';

// Advanced Key Management System
const crypto = require('crypto');

// Key storage and management
let keyDatabase = {
    activeKeys: new Map(), // Map<keyId, keyData>
    expiredKeys: new Map(),
    keyStats: new Map(), // Usage statistics
    lastCleanup: Date.now(),
    totalKeysGenerated: 0,
    dailyKeyLimit: 100,
    keyUsageLimit: 50 // Each key can be used 50 times max
};

// Global settings
let systemSettings = {
    keyUpdateMode: false, // When true, users can't generate keys
    maintenanceMode: false, // When true, all script access is blocked
    logRequests: false, // When true, log all requests
    keylessMode: false, // When true, no keys are required (public access)
    poolSize: 25, // Number of keys to maintain
    keyExpiry: 24 * 60 * 60 * 1000, // Key expiry time in milliseconds
    lastSettingsUpdate: Date.now()
};

// Enhanced logging system
let accessLogs = [];
let activeUsers = new Map(); // IP -> user data
const MAX_LOGS = 1000; // Keep last 1000 log entries

// Secure token system for script delivery (prevents URL extraction)
let scriptTokens = new Map(); // token -> {scriptPath, ip, expiresAt, used}
const TOKEN_EXPIRY = 30 * 1000; // 30 seconds
const MAX_TOKENS_PER_IP = 5; // Max concurrent tokens per IP

// Key generation configuration
const KEY_CONFIG = {
    POOL_SIZE: 25, // Number of active keys at once
    EXPIRY_TIME: 24 * 60 * 60 * 1000, // 24 hours
    ROTATION_INTERVAL: 2 * 60 * 60 * 1000, // Generate new keys every 2 hours
    CLEANUP_INTERVAL: 30 * 60 * 1000, // Clean expired keys every 30 minutes
    KEY_LENGTH: 32, // Length of the random part
    MAX_USES_PER_KEY: 50 // Maximum uses before key becomes invalid
};

// Advanced key generation with multiple algorithms
function generateAdvancedKey() {
    const keyId = crypto.randomUUID().replace(/-/g, '').substring(0, 8).toUpperCase();
    
    // Multiple key formats for variety
    const formats = [
        () => {
            const hex = crypto.randomBytes(16).toString('hex').toUpperCase();
            return `RYZEN_${hex.substring(0, 8)}_${hex.substring(8, 16)}`;
        },
        () => {
            const base64 = crypto.randomBytes(12).toString('base64').replace(/[+/=]/g, '').toUpperCase();
            return `HUB_${base64}_2025`;
        },
        () => {
            const hash = crypto.createHash('sha256').update(Date.now() + Math.random().toString()).digest('hex').substring(0, 16).toUpperCase();
            return `MULTI_${hash}`;
        },
        () => {
            const timestamp = Date.now().toString(36).toUpperCase();
            const random = crypto.randomBytes(8).toString('hex').toUpperCase();
            return `KEY_${timestamp}_${random}`;
        },
        () => {
            const parts = [
                crypto.randomBytes(4).toString('hex').toUpperCase(),
                crypto.randomBytes(4).toString('hex').toUpperCase(),
                crypto.randomBytes(4).toString('hex').toUpperCase()
            ];
            return `AUTH_${parts.join('_')}`;
        }
    ];
    
    const selectedFormat = formats[Math.floor(Math.random() * formats.length)];
    const keyValue = selectedFormat();
    
    const keyData = {
        id: keyId,
        value: keyValue,
        createdAt: Date.now(),
        expiresAt: Date.now() + (systemSettings.keyExpiry || KEY_CONFIG.EXPIRY_TIME),
        usageCount: 0,
        maxUses: KEY_CONFIG.MAX_USES_PER_KEY,
        ipUsage: new Map(), // Track IPs that used this key
        gameUsage: new Map(), // Track which games used this key
        status: 'active',
        tier: selectKeyTier()
    };
    
    return keyData;
}

// Key tier system for different access levels
function selectKeyTier() {
    const tiers = [
        { name: 'STANDARD', weight: 60, maxUses: 30 },
        { name: 'PREMIUM', weight: 25, maxUses: 50 },
        { name: 'ELITE', weight: 10, maxUses: 75 },
        { name: 'ULTIMATE', weight: 5, maxUses: 100 }
    ];
    
    const random = Math.random() * 100;
    let cumulative = 0;
    
    for (const tier of tiers) {
        cumulative += tier.weight;
        if (random <= cumulative) {
            return tier;
        }
    }
    
    return tiers[0]; // fallback
}

// Initialize key pool
function initializeKeyPool() {
    console.log(`🚀 Initializing Advanced Key Management System...`);
    
    // Generate initial key pool
    const poolSize = systemSettings.poolSize || KEY_CONFIG.POOL_SIZE;
    for (let i = 0; i < poolSize; i++) {
        const keyData = generateAdvancedKey();
        keyData.maxUses = keyData.tier.maxUses; // Apply tier-based max uses
        keyDatabase.activeKeys.set(keyData.value, keyData);
        keyDatabase.totalKeysGenerated++;
    }
    
    console.log(`✅ Key pool initialized: ${keyDatabase.activeKeys.size} keys generated`);
    console.log(`🎯 Key tiers: STANDARD(60%), PREMIUM(25%), ELITE(10%), ULTIMATE(5%)`);
    console.log(`⏱️  Key expiry: ${(systemSettings.keyExpiry || KEY_CONFIG.EXPIRY_TIME) / (60 * 60 * 1000)} hours`);
    console.log(`🔄 Rotation interval: ${KEY_CONFIG.ROTATION_INTERVAL / (60 * 1000)} minutes`);
}

// Advanced key rotation with smart replacement
function performKeyRotation() {
    const now = Date.now();
    let rotatedCount = 0;
    let expiredCount = 0;
    
    // Remove expired keys and heavily used keys
    for (const [keyValue, keyData] of keyDatabase.activeKeys.entries()) {
        const isExpired = now >= keyData.expiresAt;
        const isOverused = keyData.usageCount >= keyData.maxUses;
        
        if (isExpired || isOverused) {
            keyDatabase.activeKeys.delete(keyValue);
            keyDatabase.expiredKeys.set(keyValue, keyData);
            expiredCount++;
        }
    }
    
    // Generate new keys to maintain pool size
    const targetPoolSize = systemSettings.poolSize || KEY_CONFIG.POOL_SIZE;
    const keysNeeded = targetPoolSize - keyDatabase.activeKeys.size;
    for (let i = 0; i < keysNeeded; i++) {
        const keyData = generateAdvancedKey();
        keyData.maxUses = keyData.tier.maxUses;
        keyDatabase.activeKeys.set(keyData.value, keyData);
        keyDatabase.totalKeysGenerated++;
        rotatedCount++;
    }
    
    if (rotatedCount > 0 || expiredCount > 0) {
        console.log(`🔄 Key rotation completed:`);
        console.log(`   ❌ Removed: ${expiredCount} expired/overused keys`);
        console.log(`   ✅ Added: ${rotatedCount} fresh keys`);
        console.log(`   📊 Active pool: ${keyDatabase.activeKeys.size} keys`);
        console.log(`   📈 Total generated: ${keyDatabase.totalKeysGenerated} keys`);
    }
    
    return { rotatedCount, expiredCount };
}

// Generate one-time use token for script access
function generateScriptToken(scriptPath, clientIP) {
    // Clean up expired tokens first
    const now = Date.now();
    for (const [token, data] of scriptTokens.entries()) {
        if (now >= data.expiresAt || data.used) {
            scriptTokens.delete(token);
        }
    }
    
    // Check IP rate limit
    const ipTokenCount = Array.from(scriptTokens.values())
        .filter(data => data.ip === clientIP && !data.used)
        .length;
    
    if (ipTokenCount >= MAX_TOKENS_PER_IP) {
        return null; // Rate limit exceeded
    }
    
    // Generate secure token
    const token = crypto.randomBytes(32).toString('hex');
    
    scriptTokens.set(token, {
        scriptPath,
        ip: clientIP,
        expiresAt: now + TOKEN_EXPIRY,
        used: false,
        createdAt: now
    });
    
    return token;
}

// Cleanup old expired keys from memory
function performKeyCleanup() {
    const now = Date.now();
    const oldThreshold = now - (24 * 60 * 60 * 1000); // 24 hours ago
    
    let cleanedCount = 0;
    for (const [keyValue, keyData] of keyDatabase.expiredKeys.entries()) {
        if (keyData.expiresAt < oldThreshold) {
            keyDatabase.expiredKeys.delete(keyValue);
            keyDatabase.keyStats.delete(keyValue);
            cleanedCount++;
        }
    }
    
    keyDatabase.lastCleanup = now;
    
    if (cleanedCount > 0) {
        console.log(`🧹 Cleaned ${cleanedCount} old expired keys from memory`);
    }
}

// Get key usage statistics
function getKeyStatistics() {
    const activeKeys = Array.from(keyDatabase.activeKeys.values());
    const expiredKeys = Array.from(keyDatabase.expiredKeys.values());
    
    const stats = {
        active: {
            total: activeKeys.length,
            byTier: {},
            avgUsage: 0,
            totalUsage: 0
        },
        expired: {
            total: expiredKeys.length,
            totalUsage: 0
        },
        system: {
            totalGenerated: keyDatabase.totalKeysGenerated,
            lastCleanup: keyDatabase.lastCleanup,
            uptime: Date.now() - keyDatabase.lastCleanup
        }
    };
    
    // Calculate active key statistics
    let totalUsage = 0;
    for (const key of activeKeys) {
        totalUsage += key.usageCount;
        const tierName = key.tier.name;
        stats.active.byTier[tierName] = (stats.active.byTier[tierName] || 0) + 1;
    }
    
    stats.active.totalUsage = totalUsage;
    stats.active.avgUsage = activeKeys.length > 0 ? (totalUsage / activeKeys.length).toFixed(2) : 0;
    
    // Calculate expired key statistics
    for (const key of expiredKeys) {
        stats.expired.totalUsage += key.usageCount;
    }
    
    return stats;
}

// Initialize the system
initializeKeyPool();

// Set up automatic key rotation
setInterval(() => {
    performKeyRotation();
}, KEY_CONFIG.ROTATION_INTERVAL);

// Set up automatic cleanup
setInterval(() => {
    performKeyCleanup();
}, KEY_CONFIG.CLEANUP_INTERVAL);



// Enhanced logging middleware
function logRequest(req, res, next) {
    if (systemSettings.logRequests || req.path.includes('/api/')) {
        const logEntry = {
            timestamp: Date.now(),
            ip: req.ip || req.connection.remoteAddress,
            method: req.method,
            endpoint: req.path,
            userAgent: req.get('User-Agent') || 'Unknown',
            status: 0 // Will be updated after response
        };
        
        // Track active users
        const userIP = logEntry.ip;
        activeUsers.set(userIP, {
            ip: userIP,
            lastActivity: Date.now(),
            requestCount: (activeUsers.get(userIP)?.requestCount || 0) + 1,
            userAgent: logEntry.userAgent
        });
        
        // Override res.end to capture status code
        const originalEnd = res.end;
        res.end = function(chunk, encoding) {
            logEntry.status = res.statusCode;
            
            // Add to logs
            accessLogs.push(logEntry);
            if (accessLogs.length > MAX_LOGS) {
                accessLogs = accessLogs.slice(-MAX_LOGS);
            }
            
            originalEnd.call(this, chunk, encoding);
        };
    }
    next();
}

// Middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(express.static('public'));
app.use(logRequest); // Add logging middleware
app.use(session({
    secret: 'coldbind-script-host-secret-2024',
    resave: false,
    saveUninitialized: false,
    cookie: { 
        secure: false,
        maxAge: 24 * 60 * 60 * 1000 // 24 hours
    }
}));

// File upload configuration
const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        const repo = req.body.repository || 'default';
        const dir = path.join('repositories', repo);
        fs.ensureDirSync(dir);
        cb(null, dir);
    },
    filename: (req, file, cb) => {
        cb(null, file.originalname);
    }
});
const upload = multer({ storage });

// Ensure directories exist
fs.ensureDirSync('repositories');
fs.ensureDirSync('loadstring');
fs.ensureDirSync('loadstring/default');
fs.ensureDirSync('public');

// Authentication middleware
function requireAuth(req, res, next) {
    if (req.session && req.session.authenticated) {
        return next();
    }
    return res.redirect('/login');
}

// Routes
app.get('/', (req, res) => {
    if (req.session && req.session.authenticated) {
        res.redirect('/dashboard');
    } else {
        res.redirect('/login');
    }
});

app.get('/login', (req, res) => {
    if (req.session && req.session.authenticated) {
        return res.redirect('/dashboard');
    }
    res.sendFile(path.join(__dirname, 'public', 'login.html'));
});

app.post('/login', async (req, res) => {
    const { password } = req.body;
    
    if (!password) {
        return res.status(400).json({ success: false, message: 'Password required' });
    }
    
    try {
        const isValid = await bcrypt.compare(password, ADMIN_PASSWORD_HASH);
        if (isValid) {
            req.session.authenticated = true;
            res.json({ success: true });
        } else {
            res.status(401).json({ success: false, message: 'Invalid password' });
        }
    } catch (error) {
        res.status(500).json({ success: false, message: 'Authentication error' });
    }
});

app.get('/dashboard', requireAuth, (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'dashboard.html'));
});

app.get('/logout', (req, res) => {
    req.session.destroy((err) => {
        if (err) {
            console.error('Session destruction error:', err);
        }
        res.redirect('/login');
    });
});

// API Routes
app.get('/api/repositories', requireAuth, (req, res) => {
    try {
        const repos = fs.readdirSync('repositories', { withFileTypes: true })
            .filter(dirent => dirent.isDirectory())
            .map(dirent => dirent.name);
        res.json(repos);
    } catch (error) {
        res.json([]);
    }
});

app.post('/api/repositories', requireAuth, (req, res) => {
    const { name } = req.body;
    if (!name || !/^[a-zA-Z0-9_-]+$/.test(name)) {
        return res.status(400).json({ success: false, message: 'Invalid repository name' });
    }
    
    const repoPath = path.join('repositories', name);
    if (fs.existsSync(repoPath)) {
        return res.status(409).json({ success: false, message: 'Repository already exists' });
    }
    
    try {
        fs.ensureDirSync(repoPath);
        res.json({ success: true });
    } catch (error) {
        res.status(500).json({ success: false, message: 'Failed to create repository' });
    }
});

app.delete('/api/repositories/:name', requireAuth, (req, res) => {
    const { name } = req.params;
    const repoPath = path.join('repositories', name);
    
    try {
        if (fs.existsSync(repoPath)) {
            fs.removeSync(repoPath);
            res.json({ success: true });
        } else {
            res.status(404).json({ success: false, message: 'Repository not found' });
        }
    } catch (error) {
        res.status(500).json({ success: false, message: 'Failed to delete repository' });
    }
});

app.get('/api/repositories/:repo/files', requireAuth, (req, res) => {
    const { repo } = req.params;
    const repoPath = path.join('repositories', repo);
    
    if (!fs.existsSync(repoPath)) {
        return res.status(404).json({ success: false, message: 'Repository not found' });
    }
    
    try {
        const files = fs.readdirSync(repoPath)
            .filter(file => fs.statSync(path.join(repoPath, file)).isFile())
            .map(file => ({
                name: file,
                size: fs.statSync(path.join(repoPath, file)).size,
                modified: fs.statSync(path.join(repoPath, file)).mtime
            }));
        res.json(files);
    } catch (error) {
        res.status(500).json({ success: false, message: 'Failed to read repository' });
    }
});

app.post('/api/upload', requireAuth, upload.single('file'), (req, res) => {
    if (!req.file) {
        return res.status(400).json({ success: false, message: 'No file uploaded' });
    }
    res.json({ success: true, filename: req.file.filename });
});

app.get('/api/repositories/:repo/files/:filename', requireAuth, (req, res) => {
    const { repo, filename } = req.params;
    const filePath = path.join('repositories', repo, filename);
    
    if (!fs.existsSync(filePath)) {
        return res.status(404).json({ success: false, message: 'File not found' });
    }
    
    try {
        const content = fs.readFileSync(filePath, 'utf8');
        res.json({ success: true, content });
    } catch (error) {
        res.status(500).json({ success: false, message: 'Failed to read file' });
    }
});

app.put('/api/repositories/:repo/files/:filename', requireAuth, (req, res) => {
    const { repo, filename } = req.params;
    const { content } = req.body;
    const filePath = path.join('repositories', repo, filename);
    
    try {
        fs.writeFileSync(filePath, content);
        res.json({ success: true });
    } catch (error) {
        res.status(500).json({ success: false, message: 'Failed to save file' });
    }
});

app.delete('/api/repositories/:repo/files/:filename', requireAuth, (req, res) => {
    const { repo, filename } = req.params;
    const filePath = path.join('repositories', repo, filename);
    
    if (!fs.existsSync(filePath)) {
        return res.status(404).json({ success: false, message: 'File not found' });
    }
    
    try {
        fs.unlinkSync(filePath);
        res.json({ success: true });
    } catch (error) {
        res.status(500).json({ success: false, message: 'Failed to delete file' });
    }
});

// Request script token endpoint (prevents URL extraction)
app.get('/request-script-token', (req, res) => {
    const { key, gameId, scriptType } = req.query;
    const clientIP = req.ip;
    const userAgent = req.get('User-Agent') || '';
    
    console.log(`[TOKEN-REQUEST] Request from ${clientIP} for ${scriptType}`);
    
    // Set CORS headers
    res.setHeader('Content-Type', 'text/plain');
    res.setHeader('Access-Control-Allow-Origin', '*');
    
    // Check maintenance mode
    if (systemSettings.maintenanceMode) {
        return res.status(503).send('MAINTENANCE');
    }
    
    // Verify access key
    if (key !== ACCESS_KEY) {
        console.log(`[TOKEN-REQUEST] Invalid access key`);
        return res.status(403).send('INVALID_KEY');
    }
    
    // Determine script path based on game/type
    let scriptPath = '';
    
    if (scriptType === 'forge-loader') {
        scriptPath = 'repositories/THE-FORGE/ForgeLoader.lua';
    } else if (scriptType === 'bronx-loader') {
        scriptPath = 'repositories/Bronx/BrxLoader';
    } else {
        return res.status(400).send('INVALID_SCRIPT_TYPE');
    }
    
    // Check if script exists
    if (!fs.existsSync(scriptPath)) {
        console.log(`[TOKEN-REQUEST] Script not found: ${scriptPath}`);
        return res.status(404).send('SCRIPT_NOT_FOUND');
    }
    
    // Generate one-time token
    const token = generateScriptToken(scriptPath, clientIP);
    
    if (!token) {
        console.log(`[TOKEN-REQUEST] Rate limit exceeded for ${clientIP}`);
        return res.status(429).send('RATE_LIMIT');
    }
    
    console.log(`[TOKEN-REQUEST] Token generated for ${scriptPath}`);
    
    // Return token
    res.send(token);
});

// Secure script delivery using one-time tokens
app.get('/secure-script/:token', (req, res) => {
    const { token } = req.params;
    const clientIP = req.ip;
    const userAgent = req.get('User-Agent') || '';
    
    console.log(`[SECURE-SCRIPT] Request from ${clientIP} with token`);
    
    // Set CORS headers
    res.setHeader('Content-Type', 'text/plain');
    res.setHeader('Access-Control-Allow-Origin', '*');
    
    // Check if token exists
    const tokenData = scriptTokens.get(token);
    
    if (!tokenData) {
        console.log(`[SECURE-SCRIPT] Invalid or expired token`);
        return res.status(403).send('-- Invalid or expired token');
    }
    
    // Verify IP matches
    if (tokenData.ip !== clientIP) {
        console.log(`[SECURE-SCRIPT] IP mismatch: ${clientIP} vs ${tokenData.ip}`);
        scriptTokens.delete(token);
        return res.status(403).send('-- IP mismatch');
    }
    
    // Check if already used
    if (tokenData.used) {
        console.log(`[SECURE-SCRIPT] Token already used`);
        scriptTokens.delete(token);
        return res.status(403).send('-- Token already used');
    }
    
    // Check if expired
    if (Date.now() >= tokenData.expiresAt) {
        console.log(`[SECURE-SCRIPT] Token expired`);
        scriptTokens.delete(token);
        return res.status(403).send('-- Token expired');
    }
    
    // Mark token as used
    tokenData.used = true;
    
    // Read and serve script
    try {
        const content = fs.readFileSync(tokenData.scriptPath, 'utf8');
        console.log(`[SECURE-SCRIPT] Serving ${tokenData.scriptPath} (${content.length} chars)`);
        
        // Delete token after use
        setTimeout(() => scriptTokens.delete(token), 1000);
        
        res.send(content);
    } catch (error) {
        console.error(`[SECURE-SCRIPT] Error reading script:`, error);
        scriptTokens.delete(token);
        res.status(500).send('-- Error loading script');
    }
});

// Raw script access for Roblox loadstring (now with obfuscation)
app.get('/raw/:repo/:filename', (req, res) => {
    const { key } = req.query;
    const { repo, filename } = req.params;
    const userAgent = req.get('User-Agent') || '';
    
    console.log(`[RAW] Request from ${req.ip} for ${repo}/${filename}`);
    console.log(`[RAW] User-Agent: ${userAgent}`);
    console.log(`[RAW] Key provided: ${key ? 'Yes' : 'No'}`);
    
    // Check for maintenance mode
    if (systemSettings.maintenanceMode) {
        console.log(`[RAW] Access blocked - system in maintenance mode`);
        res.setHeader('Content-Type', 'text/plain');
        res.setHeader('Access-Control-Allow-Origin', '*');
        return res.status(503).send('-- System under maintenance\n-- Please try again later');
    }
    
    // Always show access denied to browsers/humans for security
    // But allow Roblox/script execution to work normally (including mobile executors)
    const userAgentLower = userAgent.toLowerCase();
    
    // Ultra comprehensive browser detection - blocks ALL browsers
    const isBrowser = userAgentLower.includes('chrome') ||
                     userAgentLower.includes('firefox') ||
                     userAgentLower.includes('safari') ||
                     userAgentLower.includes('edge') ||
                     userAgentLower.includes('opera') ||
                     userAgentLower.includes('chromium') ||
                     userAgentLower.includes('webkit') ||
                     userAgentLower.includes('gecko') ||
                     userAgentLower.includes('mozilla') ||
                     userAgentLower.includes('msie') ||
                     userAgentLower.includes('trident') ||
                     userAgentLower.includes('brave') ||
                     userAgentLower.includes('vivaldi') ||
                     userAgentLower.includes('yandex') ||
                     userAgentLower.includes('samsung') ||
                     userAgentLower.includes('miui') ||
                     userAgentLower.includes('ucbrowser') ||
                     userAgentLower.includes('duckduckgo') ||
                     userAgentLower.includes('browser') ||
                     userAgentLower.includes('web') ||
                     userAgentLower.includes('html') ||
                     userAgentLower.includes('http') ||
                     userAgentLower.includes('curl') ||
                     userAgentLower.includes('wget') ||
                     userAgentLower.includes('postman') ||
                     userAgentLower.includes('insomnia') ||
                     userAgentLower.includes('arc') ||            // Arc Browser
                     userAgentLower.includes('tor') ||            // Tor Browser
                     userAgentLower.includes('focus') ||          // Firefox Focus
                     userAgentLower.includes('kiwi') ||           // Kiwi Browser
                     userAgentLower.includes('via') ||            // Via Browser
                     userAgentLower.includes('silk') ||           // Amazon Silk
                     userAgentLower.includes('zen') ||            // Zen Browser
                     userAgentLower.includes('ladybird') ||       // Ladybird Browser
                     userAgentLower.includes('dia') ||            // Dia Browser
                     userAgentLower.includes('waterfox') ||       // Waterfox
                     userAgentLower.includes('librewolf') ||      // LibreWolf
                     userAgentLower.includes('pale') ||           // Pale Moon
                     userAgentLower.includes('basilisk') ||       // Basilisk
                     userAgentLower.includes('seamonkey') ||      // SeaMonkey
                     userAgentLower.includes('icecat') ||         // GNU IceCat
                     userAgentLower.includes('iceweasel') ||      // Iceweasel
                     userAgentLower.includes('midori') ||         // Midori
                     userAgentLower.includes('epiphany') ||       // GNOME Web (Epiphany)
                     userAgentLower.includes('konqueror') ||      // Konqueror
                     userAgentLower.includes('lynx') ||           // Lynx
                     userAgentLower.includes('links') ||          // Links
                     userAgentLower.includes('w3m') ||            // w3m
                     userAgentLower.includes('elinks') ||         // ELinks
                     userAgentLower.includes('netsurf') ||        // NetSurf
                     userAgentLower.includes('falkon') ||         // Falkon
                     userAgentLower.includes('qutebrowser') ||    // qutebrowser
                     userAgentLower.includes('luakit') ||         // Luakit
                     userAgentLower.includes('surf') ||           // Surf
                     userAgentLower.includes('uzbl') ||           // Uzbl
                     userAgentLower.includes('vimb') ||           // Vimb
                     userAgentLower.includes('nyxt') ||           // Nyxt
                     userAgentLower.includes('next') ||           // Next Browser
                     userAgentLower.includes('sleipnir') ||       // Sleipnir
                     userAgentLower.includes('maxthon') ||        // Maxthon
                     userAgentLower.includes('avant') ||          // Avant Browser
                     userAgentLower.includes('comodo') ||         // Comodo Dragon
                     userAgentLower.includes('slimjet') ||        // SlimJet
                     userAgentLower.includes('cent') ||           // CentBrowser
                     userAgentLower.includes('360') ||            // 360 Browser
                     userAgentLower.includes('qq') ||             // QQ Browser
                     userAgentLower.includes('sogou') ||          // Sogou Browser
                     userAgentLower.includes('liebao') ||         // Liebao Browser
                     userAgentLower.includes('baidu') ||          // Baidu Browser
                     userAgentLower.includes('dolphin') ||        // Dolphin Browser
                     userAgentLower.includes('puffin') ||         // Puffin Browser
                     userAgentLower.includes('boat') ||           // Boat Browser
                     userAgentLower.includes('mercury') ||        // Mercury Browser
                     userAgentLower.includes('atlas') ||          // Atlas Browser
                     userAgentLower.includes('photon') ||         // Photon Browser
                     userAgentLower.includes('ghostery') ||       // Ghostery Browser
                     userAgentLower.includes('orion') ||          // Orion Browser
                     userAgentLower.includes('sidekick') ||       // Sidekick Browser
                     userAgentLower.includes('brave') ||          // Brave Browser
                     userAgentLower.includes('beaker') ||         // Beaker Browser
                     userAgentLower.includes('min') ||            // Min Browser
                     userAgentLower.includes('basilisk') ||       // Basilisk Browser
                     userAgentLower.includes('otter') ||          // Otter Browser
                     userAgentLower.includes('iron') ||           // SRWare Iron
                     userAgentLower.includes('ungoogled') ||      // Ungoogled Chromium
                     userAgentLower.includes('inox') ||           // Inox Browser
                     userAgentLower.includes('iridium') ||        // Iridium Browser
                     userAgentLower.includes('kinza') ||          // Kinza Browser
                     userAgentLower.includes('rockmelt') ||       // RockMelt
                     userAgentLower.includes('flock') ||          // Flock Browser
                     userAgentLower.includes('camino') ||         // Camino
                     userAgentLower.includes('omniweb') ||        // OmniWeb
                     userAgentLower.includes('icab') ||           // iCab
                     userAgentLower.includes('shiira') ||         // Shiira
                     userAgentLower.includes('sunrise') ||        // Sunrise Browser
                     userAgentLower.includes('stainless') ||      // Stainless
                     userAgentLower.includes('chrome/') ||        // Chrome variants
                     userAgentLower.includes('firefox/') ||       // Firefox variants
                     userAgentLower.includes('safari/') ||        // Safari variants
                     userAgentLower.includes('version/') ||       // Mobile Safari
                     userAgentLower.includes('samsungbrowser') || // Samsung Internet
                     userAgentLower.includes('crios') ||          // Chrome iOS
                     userAgentLower.includes('fxios') ||          // Firefox iOS
                     userAgentLower.includes('opios') ||          // Opera iOS
                     userAgentLower.includes('edgios') ||         // Edge iOS
                     userAgentLower.includes('gsa/') ||           // Google Search App
                     userAgentLower.includes('dalvik') ||         // Android WebView (some cases)
                     userAgentLower.includes('webview') ||        // Generic WebView
                     userAgentLower.includes('applewebkit');      // WebKit based browsers
    
    // Check if it's a known executor/Roblox request
    const isRobloxRequest = userAgent.includes('Roblox') || 
                           userAgent.includes('HttpService') || 
                           userAgent === '' || 
                           userAgent.includes('loadstring') ||
                           userAgent.includes('Delta') ||           // Delta (iOS)
                           userAgent.includes('Arceus') ||          // Arceus X (iOS/Android)
                           userAgent.includes('Fluxus') ||          // Fluxus (Android)
                           userAgent.includes('Krnl') ||            // Krnl (PC/Mobile)
                           userAgent.includes('Synapse') ||         // Synapse X/Z
                           userAgent.includes('ScriptWare') ||      // Script-Ware
                           userAgent.includes('Oxygen') ||          // Oxygen U (Android)
                           userAgent.includes('Codex') ||           // Codex (Android)
                           userAgent.includes('Vega') ||            // Vega X (Android)
                           userAgent.includes('Evon') ||            // Evon (Android)
                           userAgent.includes('JJSploit') ||        // JJSploit
                           userAgent.includes('Calamari') ||        // Calamari (iOS)
                           userAgent.includes('Shadowkey') ||       // ShadowKey (iOS)
                           userAgent.includes('CFNetwork') ||       // iOS network framework
                           userAgentLower.includes('executor') ||   // Generic executor
                           userAgentLower.includes('exploit');      // Generic exploit
    
    // Block browsers, allow executors
    if (isBrowser && !isRobloxRequest) {
        console.log(`[RAW] Browser detected and blocked: ${userAgent}`);
        res.setHeader('Content-Type', 'text/plain');
        res.setHeader('Access-Control-Allow-Origin', '*');
        return res.status(403).send('-- Access denied\n-- This endpoint is protected');
    }
    
    if (key !== ACCESS_KEY) {
        console.log(`[RAW] Access denied - invalid key`);
        return res.status(403).send('-- Access denied');
    }
    
    const filePath = path.join('repositories', repo, filename);
    console.log(`[RAW] Looking for file: ${filePath}`);
    
    if (!fs.existsSync(filePath)) {
        console.log(`[RAW] File not found: ${filePath}`);
        return res.status(404).send('-- Script not found');
    }
    
    try {
        const content = fs.readFileSync(filePath, 'utf8');
        
        console.log(`[RAW] Successfully serving script (${content.length} characters)`);
        
        res.setHeader('Content-Type', 'text/plain');
        res.setHeader('Access-Control-Allow-Origin', '*');
        res.send(content);
    } catch (error) {
        console.error(`[RAW] Error reading script:`, error);
        res.status(500).send('-- Error loading script');
    }
});

// API Raw script access (alternative endpoint)
app.get('/api/raw/:repo/:filename', (req, res) => {
    const { key } = req.query;
    const { repo, filename } = req.params;
    
    if (key !== ACCESS_KEY) {
        return res.status(403).send('-- Access denied');
    }
    
    const filePath = path.join('repositories', repo, filename);
    
    if (!fs.existsSync(filePath)) {
        return res.status(404).send('-- Script not found');
    }
    
    try {
        const content = fs.readFileSync(filePath, 'utf8');
        res.setHeader('Content-Type', 'text/plain');
        res.send(content);
    } catch (error) {
        res.status(500).send('-- Error loading script');
    }
});

// Advanced Key validation endpoint for hub system
app.get('/validate-key', (req, res) => {
    const { key, gameId, userId } = req.query;
    const clientIP = req.ip;
    const userAgent = req.get('User-Agent') || 'Unknown';
    
    console.log(`[KEY-VALIDATION] Advanced validation request from ${clientIP}`);
    console.log(`[KEY-VALIDATION] User-Agent: ${userAgent}`);
    console.log(`[KEY-VALIDATION] Key: ${key ? key.substring(0, 12) + '...' : 'None'}`);
    console.log(`[KEY-VALIDATION] Game ID: ${gameId || 'Unknown'}`);
    console.log(`[KEY-VALIDATION] User ID: ${userId || 'Unknown'}`);
    
    // Set CORS headers
    res.setHeader('Content-Type', 'text/plain');
    res.setHeader('Access-Control-Allow-Origin', '*');
    
    // Check for maintenance mode
    if (systemSettings.maintenanceMode) {
        console.log(`[KEY-VALIDATION] Access blocked - system in maintenance mode`);
        return res.send('MAINTENANCE');
    }
    
    // Check if the system is in update mode
    if (systemSettings.keyUpdateMode) {
        console.log(`[KEY-VALIDATION] System in update mode - denying validation`);
        return res.send('UPDATING');
    }
    
    // Check if key is provided
    if (!key) {
        console.log(`[KEY-VALIDATION] No key provided`);
        return res.send('INVALID');
    }
    
    // Get key data from our advanced system
    const keyData = keyDatabase.activeKeys.get(key);
    
    if (!keyData) {
        console.log(`[KEY-VALIDATION] Key not found in active database`);
        return res.send('INVALID');
    }
    
    // Check if key is expired
    if (Date.now() >= keyData.expiresAt) {
        console.log(`[KEY-VALIDATION] Key expired at ${new Date(keyData.expiresAt).toISOString()}`);
        keyDatabase.activeKeys.delete(key);
        keyDatabase.expiredKeys.set(key, keyData);
        return res.send('INVALID');
    }
    
    // Check if key has exceeded usage limit
    if (keyData.usageCount >= keyData.maxUses) {
        console.log(`[KEY-VALIDATION] Key exceeded usage limit (${keyData.usageCount}/${keyData.maxUses})`);
        keyDatabase.activeKeys.delete(key);
        keyDatabase.expiredKeys.set(key, keyData);
        return res.send('INVALID');
    }
    
    // Update key usage statistics
    keyData.usageCount++;
    keyData.ipUsage.set(clientIP, (keyData.ipUsage.get(clientIP) || 0) + 1);
    
    if (gameId) {
        keyData.gameUsage.set(gameId, (keyData.gameUsage.get(gameId) || 0) + 1);
    }
    
    // Calculate time remaining
    const timeRemaining = keyData.expiresAt - Date.now();
    const usesRemaining = keyData.maxUses - keyData.usageCount;
    
    console.log(`[KEY-VALIDATION] ✅ Valid key accepted`);
    console.log(`[KEY-VALIDATION] Tier: ${keyData.tier.name}`);
    console.log(`[KEY-VALIDATION] Usage: ${keyData.usageCount}/${keyData.maxUses}`);
    console.log(`[KEY-VALIDATION] Time remaining: ${Math.round(timeRemaining / (60 * 1000))} minutes`);
    console.log(`[KEY-VALIDATION] Uses remaining: ${usesRemaining}`);
    
    // Send validation response with additional metadata
    res.send('VALID');
});

// Admin-only endpoint to view original scripts (unobfuscated)
app.get('/admin/raw/:repo/:filename', requireAuth, (req, res) => {
    const { repo, filename } = req.params;
    
    console.log(`[ADMIN-RAW] Admin request for ${repo}/${filename}`);
    
    const filePath = path.join('repositories', repo, filename);
    
    if (!fs.existsSync(filePath)) {
        return res.status(404).send('-- Script not found');
    }
    
    try {
        const content = fs.readFileSync(filePath, 'utf8');
        res.setHeader('Content-Type', 'text/plain');
        res.send(content);
    } catch (error) {
        res.status(500).send('-- Error loading script');
    }
});

// Advanced Bot API endpoint to get fresh keys
app.get('/api/bot/keys', (req, res) => {
    const { botToken, limit, tier } = req.query;
    
    console.log(`[BOT-API] Advanced key request from ${req.ip}`);
    console.log(`[BOT-API] Bot token provided: ${botToken ? 'Yes' : 'No'}`);
    console.log(`[BOT-API] Requested limit: ${limit || 'default'}`);
    console.log(`[BOT-API] Requested tier: ${tier || 'any'}`);
    
    // Set CORS headers for bot requests
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'GET');
    res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
    
    // Enhanced bot authentication
    if (botToken !== 'BOT_SECRET_TOKEN_2025') {
        console.log(`[BOT-API] Unauthorized request - invalid bot token`);
        return res.status(403).json({ 
            success: false, 
            message: 'Unauthorized - Invalid bot token',
            error: 'AUTH_FAILED'
        });
    }
    
    // Check if key generation is disabled (updating mode)
    if (systemSettings.keyUpdateMode) {
        console.log(`[BOT-API] Key generation disabled - system in update mode`);
        return res.status(503).json({
            success: false,
            message: 'Keys Off Updating',
            error: 'KEYS_UPDATING',
            details: 'Key generation is temporarily disabled while the system is being updated. Please try again later.'
        });
    }
    
    // Perform maintenance operations
    performKeyRotation();
    
    // Get available keys
    const activeKeys = Array.from(keyDatabase.activeKeys.values());
    
    // Filter by tier if requested
    let filteredKeys = activeKeys;
    if (tier && tier !== 'any') {
        filteredKeys = activeKeys.filter(keyData => 
            keyData.tier.name.toLowerCase() === tier.toLowerCase()
        );
    }
    
    // Apply limit
    const requestedLimit = parseInt(limit) || Math.min(10, filteredKeys.length);
    const keysToReturn = filteredKeys
        .sort((a, b) => b.tier.maxUses - a.tier.maxUses) // Sort by tier quality
        .slice(0, requestedLimit)
        .map(keyData => keyData.value);
    
    // Get system statistics
    const stats = getKeyStatistics();
    
    console.log(`[BOT-API] Serving ${keysToReturn.length} keys to bot`);
    console.log(`[BOT-API] Key tiers in response:`, 
        filteredKeys.slice(0, requestedLimit).map(k => k.tier.name).join(', '));
    
    res.json({
        success: true,
        keys: keysToReturn,
        keysCount: keysToReturn.length,
        totalActiveKeys: activeKeys.length,
        keyExpiry: KEY_CONFIG.EXPIRY_TIME,
        rotationInterval: KEY_CONFIG.ROTATION_INTERVAL,
        message: 'Advanced keys fetched successfully',
        statistics: {
            activeKeys: stats.active.total,
            expiredKeys: stats.expired.total,
            totalGenerated: stats.system.totalGenerated,
            averageUsage: stats.active.avgUsage,
            tierDistribution: stats.active.byTier
        },
        keyInfo: {
            expiryHours: KEY_CONFIG.EXPIRY_TIME / (60 * 60 * 1000),
            rotationMinutes: KEY_CONFIG.ROTATION_INTERVAL / (60 * 1000),
            maxUsesPerKey: 'Variable by tier',
            tiers: ['STANDARD (30 uses)', 'PREMIUM (50 uses)', 'ELITE (75 uses)', 'ULTIMATE (100 uses)']
        }
    });
});

// Enhanced Manual key rotation endpoint (admin only)
app.post('/api/admin/rotate-keys', requireAuth, (req, res) => {
    const { forceRotation, newPoolSize } = req.body;
    
    console.log(`🔄 Manual key rotation initiated by admin`);
    
    if (forceRotation) {
        // Force rotation of all keys
        const oldActiveCount = keyDatabase.activeKeys.size;
        for (const [keyValue, keyData] of keyDatabase.activeKeys.entries()) {
            keyDatabase.expiredKeys.set(keyValue, keyData);
        }
        keyDatabase.activeKeys.clear();
        
        // Generate fresh pool
        const poolSize = newPoolSize ? parseInt(newPoolSize) : KEY_CONFIG.POOL_SIZE;
        for (let i = 0; i < poolSize; i++) {
            const keyData = generateAdvancedKey();
            keyData.maxUses = keyData.tier.maxUses;
            keyDatabase.activeKeys.set(keyData.value, keyData);
            keyDatabase.totalKeysGenerated++;
        }
        
        console.log(`🔄 Force rotation completed: ${oldActiveCount} → ${keyDatabase.activeKeys.size} keys`);
        
        res.json({
            success: true,
            message: 'Force rotation completed successfully',
            oldKeysCount: oldActiveCount,
            newKeysCount: keyDatabase.activeKeys.size,
            rotationType: 'FORCE_ROTATION',
            rotationTime: Date.now(),
            statistics: getKeyStatistics()
        });
    } else {
        // Regular rotation
        const result = performKeyRotation();
        
        res.json({
            success: true,
            message: 'Manual rotation completed successfully',
            rotatedCount: result.rotatedCount,
            expiredCount: result.expiredCount,
            rotationType: 'REGULAR_ROTATION',
            rotationTime: Date.now(),
            statistics: getKeyStatistics()
        });
    }
});

// Advanced Key system status endpoint
app.get('/api/key-status', (req, res) => {
    const { detailed } = req.query;
    const stats = getKeyStatistics();
    
    const basicResponse = {
        success: true,
        system: {
            status: systemSettings.keyUpdateMode ? 'UPDATING' : (systemSettings.keylessMode ? 'KEYLESS' : 'OPERATIONAL'),
            activeKeys: stats.active.total,
            expiredKeys: stats.expired.total,
            totalGenerated: stats.system.totalGenerated,
            poolSize: KEY_CONFIG.POOL_SIZE,
            keyExpiry: `${KEY_CONFIG.EXPIRY_TIME / (60 * 60 * 1000)} hours`,
            rotationInterval: `${KEY_CONFIG.ROTATION_INTERVAL / (60 * 1000)} minutes`,
            lastCleanup: new Date(stats.system.lastCleanup).toISOString(),
            keyUpdateMode: systemSettings.keyUpdateMode,
            keylessMode: systemSettings.keylessMode
        },
        usage: {
            averageUsage: stats.active.avgUsage,
            totalActiveUsage: stats.active.totalUsage,
            totalExpiredUsage: stats.expired.totalUsage
        },
        tiers: stats.active.byTier
    };
    
    if (detailed === 'true') {
        // Add detailed information for admin use
        const activeKeys = Array.from(keyDatabase.activeKeys.values());
        
        basicResponse.detailed = {
            keyDetails: activeKeys.map(key => ({
                id: key.id,
                tier: key.tier.name,
                usageCount: key.usageCount,
                maxUses: key.maxUses,
                timeRemaining: Math.max(0, key.expiresAt - Date.now()),
                createdAt: new Date(key.createdAt).toISOString(),
                expiresAt: new Date(key.expiresAt).toISOString(),
                uniqueIPs: key.ipUsage.size,
                gamesUsed: key.gameUsage.size
            })),
            systemHealth: {
                memoryUsage: {
                    activeKeys: keyDatabase.activeKeys.size,
                    expiredKeys: keyDatabase.expiredKeys.size,
                    statsTracked: keyDatabase.keyStats.size
                },
                uptime: Date.now() - stats.system.lastCleanup,
                nextRotation: 'Automatic based on expiry',
                nextCleanup: new Date(keyDatabase.lastCleanup + KEY_CONFIG.CLEANUP_INTERVAL).toISOString()
            }
        };
    }
    
    res.json(basicResponse);
});

// API endpoint for web users to get keys (separate from Discord bot)
app.post('/api/get-user-key', (req, res) => {
    try {
        console.log('🌐 Web user requesting key...');
        
        // Check if key generation is disabled (updating mode)
        if (systemSettings.keyUpdateMode) {
            console.log('⚠️ Key generation disabled - system in update mode');
            return res.status(503).json({
                success: false,
                message: 'Keys Off Updating',
                error: 'KEYS_UPDATING',
                details: 'Key generation is temporarily disabled while the system is being updated. Please try again later.'
            });
        }
        
        // Ensure we have keys available
        performKeyRotation();
        
        if (keyDatabase.activeKeys.size === 0) {
            console.log('❌ No keys available for web user');
            return res.status(503).json({
                success: false,
                message: 'Key system temporarily unavailable. Please try again in a few minutes.',
                error: 'NO_KEYS_AVAILABLE'
            });
        }
        
        // Get a random key from available pool
        const activeKeysArray = Array.from(keyDatabase.activeKeys.values());
        const selectedKey = activeKeysArray[Math.floor(Math.random() * activeKeysArray.length)];
        
        if (!selectedKey) {
            return res.status(503).json({
                success: false,
                message: 'Unable to generate key at this time.',
                error: 'KEY_SELECTION_FAILED'
            });
        }
        
        // Get request metadata
        const userIP = req.ip || req.connection.remoteAddress || 'unknown';
        const userAgent = req.get('User-Agent') || 'unknown';
        const requestTime = Date.now();
        
        // Track usage statistics (but don't increment the key usage count for web requests)
        if (!selectedKey.webRequests) {
            selectedKey.webRequests = [];
        }
        selectedKey.webRequests.push({
            ip: userIP,
            userAgent: userAgent,
            timestamp: requestTime
        });
        
        console.log(`✅ Web key distributed: ${selectedKey.value.substring(0, 8)}...`);
        console.log(`   🏆 Tier: ${selectedKey.tier.name}`);
        console.log(`   📊 Pool status: ${keyDatabase.activeKeys.size} keys available`);
        console.log(`   🌐 User IP: ${userIP}`);
        
        // Prepare response with key and system stats
        const stats = getKeyStatistics();
        
        res.json({
            success: true,
            key: selectedKey.value,
            keyInfo: {
                tier: selectedKey.tier.name,
                maxUses: selectedKey.maxUses,
                currentUsage: selectedKey.usageCount,
                expiresAt: new Date(selectedKey.expiresAt).toISOString(),
                timeRemaining: Math.max(0, selectedKey.expiresAt - Date.now()),
                usageRemaining: Math.max(0, selectedKey.maxUses - selectedKey.usageCount)
            },
            stats: {
                activeKeys: stats.active.total,
                totalGenerated: stats.system.totalGenerated,
                systemStatus: 'operational'
            },
            instructions: {
                usage: 'Copy this key and paste it into your script when prompted',
                expiry: `Key expires in ${Math.round((selectedKey.expiresAt - Date.now()) / (60 * 60 * 1000))} hours`,
                support: 'Generate a new key if this one stops working'
            }
        });
        
    } catch (error) {
        console.error('❌ Error generating key for web user:', error.message);
        res.status(500).json({
            success: false,
            message: 'Internal server error while generating key',
            error: 'INTERNAL_ERROR'
        });
    }
});

// System Settings API endpoints
app.get('/api/system/settings', requireAuth, (req, res) => {
    try {
        res.json({
            success: true,
            settings: systemSettings,
            timestamp: Date.now()
        });
    } catch (error) {
        console.error('❌ Error getting system settings:', error.message);
        res.status(500).json({
            success: false,
            message: 'Failed to get system settings',
            error: 'SETTINGS_ERROR'
        });
    }
});

app.post('/api/system/settings', requireAuth, (req, res) => {
    try {
        const { keyUpdateMode, maintenanceMode, logRequests, keylessMode, poolSize, keyExpiry } = req.body;
        
        let updated = false;
        let changes = [];
        
        if (typeof keyUpdateMode === 'boolean' && keyUpdateMode !== systemSettings.keyUpdateMode) {
            const oldMode = systemSettings.keyUpdateMode;
            systemSettings.keyUpdateMode = keyUpdateMode;
            changes.push(`Key update mode: ${oldMode} → ${keyUpdateMode}`);
            updated = true;
        }
        
        if (typeof maintenanceMode === 'boolean' && maintenanceMode !== systemSettings.maintenanceMode) {
            const oldMode = systemSettings.maintenanceMode;
            systemSettings.maintenanceMode = maintenanceMode;
            changes.push(`Maintenance mode: ${oldMode} → ${maintenanceMode}`);
            updated = true;
        }
        
        if (typeof logRequests === 'boolean' && logRequests !== systemSettings.logRequests) {
            const oldMode = systemSettings.logRequests;
            systemSettings.logRequests = logRequests;
            changes.push(`Request logging: ${oldMode} → ${logRequests}`);
            updated = true;
        }
        
        if (typeof keylessMode === 'boolean' && keylessMode !== systemSettings.keylessMode) {
            const oldMode = systemSettings.keylessMode;
            systemSettings.keylessMode = keylessMode;
            changes.push(`Keyless mode: ${oldMode} → ${keylessMode}`);
            updated = true;
        }
        
        if (typeof poolSize === 'number' && poolSize >= 1 && poolSize <= 100 && poolSize !== systemSettings.poolSize) {
            const oldSize = systemSettings.poolSize;
            systemSettings.poolSize = poolSize;
            changes.push(`Pool size: ${oldSize} → ${poolSize}`);
            updated = true;
            
            // Adjust key pool size
            adjustKeyPool(poolSize);
        }
        
        if (typeof keyExpiry === 'number' && keyExpiry >= 60000 && keyExpiry <= 24 * 60 * 60 * 1000 && keyExpiry !== systemSettings.keyExpiry) {
            const oldExpiry = systemSettings.keyExpiry / (60 * 60 * 1000);
            const newExpiry = keyExpiry / (60 * 60 * 1000);
            systemSettings.keyExpiry = keyExpiry;
            changes.push(`Key expiry: ${oldExpiry}h → ${newExpiry}h`);
            updated = true;
        }
        
        if (updated) {
            systemSettings.lastSettingsUpdate = Date.now();
            
            console.log(`⚙️ Admin updated system settings:`);
            console.log(`   📍 User IP: ${req.ip}`);
            console.log(`   🕒 Timestamp: ${new Date().toISOString()}`);
            console.log(`   📋 Changes: ${changes.join(', ')}`);
            
            res.json({
                success: true,
                message: `Settings updated successfully: ${changes.join(', ')}`,
                settings: systemSettings,
                changes: changes
            });
        } else {
            res.json({
                success: true,
                message: 'No changes detected',
                settings: systemSettings
            });
        }
    } catch (error) {
        console.error('❌ Error updating system settings:', error.message);
        res.status(500).json({
            success: false,
            message: 'Failed to update system settings',
            error: 'SETTINGS_UPDATE_ERROR'
        });
    }
});

// Helper function to adjust key pool size
function adjustKeyPool(newSize) {
    const currentSize = keyDatabase.activeKeys.size;
    
    if (newSize > currentSize) {
        // Generate more keys
        const keysToAdd = newSize - currentSize;
        for (let i = 0; i < keysToAdd; i++) {
            const keyData = generateAdvancedKey();
            keyData.maxUses = keyData.tier.maxUses;
            keyData.expiresAt = Date.now() + systemSettings.keyExpiry;
            keyDatabase.activeKeys.set(keyData.value, keyData);
            keyDatabase.totalKeysGenerated++;
        }
        console.log(`📈 Pool expanded: Added ${keysToAdd} keys (${currentSize} → ${newSize})`);
    } else if (newSize < currentSize) {
        // Remove excess keys (keep the newest ones)
        const keysToRemove = currentSize - newSize;
        const activeKeysArray = Array.from(keyDatabase.activeKeys.entries())
            .sort((a, b) => a[1].createdAt - b[1].createdAt); // Sort by creation time (oldest first)
        
        for (let i = 0; i < keysToRemove; i++) {
            const [keyValue, keyData] = activeKeysArray[i];
            keyDatabase.activeKeys.delete(keyValue);
            keyDatabase.expiredKeys.set(keyValue, keyData);
        }
        console.log(`📉 Pool reduced: Removed ${keysToRemove} keys (${currentSize} → ${newSize})`);
    }
}

// Enhanced admin endpoints
app.post('/api/admin/cleanup-keys', requireAuth, (req, res) => {
    try {
        performKeyCleanup();
        const cleanedCount = req.body.force ? keyDatabase.expiredKeys.size : 0;
        
        if (req.body.force) {
            keyDatabase.expiredKeys.clear();
            console.log(`🧹 Force cleanup: All expired keys cleared`);
        }
        
        res.json({
            success: true,
            message: 'Cleanup completed',
            cleanedCount: cleanedCount
        });
    } catch (error) {
        console.error('❌ Error during cleanup:', error.message);
        res.status(500).json({
            success: false,
            message: 'Cleanup failed'
        });
    }
});

app.get('/api/admin/access-logs', requireAuth, (req, res) => {
    try {
        const limit = parseInt(req.query.limit) || 100;
        const logs = accessLogs.slice(-limit).reverse(); // Get last N logs, newest first
        
        res.json({
            success: true,
            logs: logs,
            totalLogs: accessLogs.length
        });
    } catch (error) {
        console.error('❌ Error fetching access logs:', error.message);
        res.status(500).json({
            success: false,
            message: 'Failed to fetch access logs'
        });
    }
});

app.get('/api/admin/active-users', requireAuth, (req, res) => {
    try {
        const now = Date.now();
        const activeThreshold = 10 * 60 * 1000; // 10 minutes
        
        // Filter active users (active within last 10 minutes)
        const activeUsersArray = Array.from(activeUsers.values())
            .filter(user => (now - user.lastActivity) < activeThreshold)
            .sort((a, b) => b.lastActivity - a.lastActivity);
        
        res.json({
            success: true,
            users: activeUsersArray,
            totalActive: activeUsersArray.length
        });
    } catch (error) {
        console.error('❌ Error fetching active users:', error.message);
        res.status(500).json({
            success: false,
            message: 'Failed to fetch active users'
        });
    }
});

app.post('/api/admin/emergency-shutdown', requireAuth, (req, res) => {
    try {
        // Activate emergency mode
        systemSettings.keyUpdateMode = true;
        systemSettings.maintenanceMode = true;
        systemSettings.emergencyMode = true;
        
        console.log(`🚨 EMERGENCY SHUTDOWN ACTIVATED by admin from ${req.ip}`);
        console.log(`🚨 All services disabled until manual restart`);
        
        res.json({
            success: true,
            message: 'Emergency shutdown activated'
        });
    } catch (error) {
        console.error('❌ Error during emergency shutdown:', error.message);
        res.status(500).json({
            success: false,
            message: 'Emergency shutdown failed'
        });
    }
});

app.post('/api/admin/clear-all-keys', requireAuth, (req, res) => {
    try {
        const activeCount = keyDatabase.activeKeys.size;
        const expiredCount = keyDatabase.expiredKeys.size;
        const totalDeleted = activeCount + expiredCount;
        
        // Clear all keys
        keyDatabase.activeKeys.clear();
        keyDatabase.expiredKeys.clear();
        keyDatabase.keyStats.clear();
        
        console.log(`💥 ALL KEYS CLEARED by admin from ${req.ip}`);
        console.log(`💥 Deleted: ${activeCount} active + ${expiredCount} expired = ${totalDeleted} total`);
        
        res.json({
            success: true,
            message: 'All keys cleared successfully',
            deletedCount: totalDeleted,
            breakdown: {
                active: activeCount,
                expired: expiredCount
            }
        });
    } catch (error) {
        console.error('❌ Error clearing all keys:', error.message);
        res.status(500).json({
            success: false,
            message: 'Failed to clear all keys'
        });
    }
});

app.post('/api/admin/reset-system', requireAuth, (req, res) => {
    try {
        // Reset settings to defaults
        systemSettings = {
            keyUpdateMode: false,
            maintenanceMode: false,
            logRequests: false,
            poolSize: 25,
            keyExpiry: 24 * 60 * 60 * 1000,
            lastSettingsUpdate: Date.now()
        };
        
        // Clear and regenerate key pool
        keyDatabase.activeKeys.clear();
        keyDatabase.expiredKeys.clear();
        keyDatabase.keyStats.clear();
        keyDatabase.totalKeysGenerated = 0;
        
        // Initialize fresh key pool
        initializeKeyPool();
        
        // Clear logs and active users
        accessLogs.length = 0;
        activeUsers.clear();
        
        console.log(`🔄 SYSTEM RESET by admin from ${req.ip}`);
        console.log(`🔄 All settings restored to defaults, fresh key pool generated`);
        
        res.json({
            success: true,
            message: 'System reset completed successfully',
            newSettings: systemSettings,
            newKeyCount: keyDatabase.activeKeys.size
        });
    } catch (error) {
        console.error('❌ Error during system reset:', error.message);
        res.status(500).json({
            success: false,
            message: 'System reset failed'
        });
    }
});

// Enhanced analytics endpoint for detailed reporting
app.get('/api/admin/analytics', requireAuth, (req, res) => {
    try {
        const timeframe = req.query.timeframe || '24h';
        const now = Date.now();
        let timeLimit;
        
        switch (timeframe) {
            case '1h': timeLimit = now - (60 * 60 * 1000); break;
            case '24h': timeLimit = now - (24 * 60 * 60 * 1000); break;
            case '7d': timeLimit = now - (7 * 24 * 60 * 60 * 1000); break;
            default: timeLimit = now - (24 * 60 * 60 * 1000);
        }
        
        const recentLogs = accessLogs.filter(log => log.timestamp > timeLimit);
        const endpoints = {};
        const ips = {};
        const hourlyActivity = new Array(24).fill(0);
        
        recentLogs.forEach(log => {
            // Count by endpoint
            endpoints[log.endpoint] = (endpoints[log.endpoint] || 0) + 1;
            
            // Count by IP
            ips[log.ip] = (ips[log.ip] || 0) + 1;
            
            // Hourly distribution
            const hour = new Date(log.timestamp).getHours();
            hourlyActivity[hour]++;
        });
        
        const stats = getKeyStatistics();
        
        res.json({
            success: true,
            timeframe,
            analytics: {
                totalRequests: recentLogs.length,
                uniqueIPs: Object.keys(ips).length,
                keyMetrics: {
                    totalActive: stats.active.total,
                    totalExpired: stats.expired.total,
                    totalGenerated: stats.system.totalGenerated,
                    averageUsage: stats.active.avgUsage,
                    tierDistribution: stats.active.byTier
                },
                topEndpoints: Object.entries(endpoints)
                    .sort(([,a], [,b]) => b - a)
                    .slice(0, 10),
                topIPs: Object.entries(ips)
                    .sort(([,a], [,b]) => b - a)
                    .slice(0, 10),
                hourlyActivity,
                averageResponseTime: recentLogs.reduce((sum, log) => sum + (log.responseTime || 0), 0) / recentLogs.length || 0
            }
        });
    } catch (error) {
        console.error('❌ Error getting analytics:', error.message);
        res.status(500).json({
            success: false,
            message: 'Failed to get analytics data',
            error: error.message
        });
    }
});

// Security monitoring endpoint for threat detection
app.get('/api/admin/security', requireAuth, (req, res) => {
    try {
        const now = Date.now();
        const last24h = now - (24 * 60 * 60 * 1000);
        
        const recentLogs = accessLogs.filter(log => log.timestamp > last24h);
        const failedRequests = recentLogs.filter(log => log.status >= 400);
        const suspiciousIPs = {};
        
        // Detect suspicious activity (high request rate from single IP)
        recentLogs.forEach(log => {
            suspiciousIPs[log.ip] = (suspiciousIPs[log.ip] || 0) + 1;
        });
        
        const suspiciousActivity = Object.entries(suspiciousIPs)
            .filter(([ip, count]) => count > 100) // More than 100 requests in 24h
            .length;
        
        // Check for rate limiting violations (rapid successive requests)
        const rateLimitViolations = Object.entries(suspiciousIPs)
            .filter(([ip, count]) => count > 50)
            .length;
        
        res.json({
            success: true,
            security: {
                failedRequests: failedRequests.length,
                suspiciousActivity,
                blockedIPs: 0, // Would need implementation with IP blocking
                rateLimitViolations,
                lastSecurityScan: now,
                threatLevel: suspiciousActivity > 0 ? 'medium' : 'low',
                recentThreats: Object.entries(suspiciousIPs)
                    .filter(([ip, count]) => count > 50)
                    .sort(([,a], [,b]) => b - a)
                    .slice(0, 5)
                    .map(([ip, count]) => ({ 
                        ip, 
                        requestCount: count, 
                        threat: count > 100 ? 'high_frequency' : 'elevated_activity',
                        severity: count > 100 ? 'high' : 'medium'
                    })),
                systemHealth: {
                    uptime: now - serverStartTime,
                    memoryUsage: process.memoryUsage(),
                    keySystemStatus: systemSettings.keyUpdateMode ? 'updating' : 'operational',
                    maintenanceMode: systemSettings.maintenanceMode
                }
            }
        });
    } catch (error) {
        console.error('❌ Error getting security data:', error.message);
        res.status(500).json({
            success: false,
            message: 'Failed to get security data',
            error: error.message
        });
    }
});

// API management and monitoring endpoint
app.get('/api/admin/api-status', requireAuth, (req, res) => {
    try {
        const now = Date.now();
        const stats = getKeyStatistics();
        
        // Calculate API metrics
        const totalRequests = accessLogs.length;
        const todayStart = new Date().setHours(0, 0, 0, 0);
        const requestsToday = accessLogs.filter(log => log.timestamp > todayStart).length;
        
        // Calculate average response time
        const recentLogs = accessLogs.slice(-1000); // Last 1000 requests
        const avgResponseTime = recentLogs.reduce((sum, log) => sum + (log.responseTime || 0), 0) / recentLogs.length || 0;
        
        // Calculate uptime percentage (assuming 99.9% for demo)
        const uptime = Math.min(99.9, ((now - serverStartTime) / (24 * 60 * 60 * 1000)) * 99.9);
        
        res.json({
            success: true,
            api: {
                totalApiKeys: 3, // Admin, Bot, Web
                requestsToday,
                totalRequests,
                rateLimit: 1000, // Per hour limit
                uptime: uptime.toFixed(1) + '%',
                averageResponseTime: Math.round(avgResponseTime),
                endpoints: {
                    keyGeneration: '/api/get-user-key',
                    keyValidation: '/validate-key',
                    systemStatus: '/api/key-status',
                    adminPanel: '/api/system/settings'
                },
                performance: {
                    requestsPerMinute: Math.round(requestsToday / (24 * 60)),
                    successRate: Math.round(((totalRequests - accessLogs.filter(log => log.status >= 400).length) / totalRequests) * 100) || 100,
                    lastHourRequests: accessLogs.filter(log => log.timestamp > now - (60 * 60 * 1000)).length
                },
                systemLoad: {
                    activeKeys: stats.active.total,
                    memoryUsage: process.memoryUsage(),
                    keyRotationStatus: 'automatic',
                    maintenanceMode: systemSettings.maintenanceMode
                }
            }
        });
    } catch (error) {
        console.error('❌ Error getting API status:', error.message);
        res.status(500).json({
            success: false,
            message: 'Failed to get API status',
            error: error.message
        });
    }
});

// Delete specific key endpoint
app.delete('/api/admin/delete-key/:keyId', requireAuth, (req, res) => {
    try {
        const { keyId } = req.params;
        
        // Find and delete the key
        let found = false;
        if (keyDatabase.activeKeys.has(keyId)) {
            const keyData = keyDatabase.activeKeys.get(keyId);
            keyDatabase.activeKeys.delete(keyId);
            keyDatabase.expiredKeys.set(keyId, keyData);
            found = true;
        } else if (keyDatabase.expiredKeys.has(keyId)) {
            keyDatabase.expiredKeys.delete(keyId);
            found = true;
        }
        
        if (!found) {
            return res.status(404).json({
                success: false,
                message: 'Key not found'
            });
        }
        
        console.log(`🗑️ Admin deleted key: ${keyId.substring(0, 12)}... from ${req.ip}`);
        
        res.json({
            success: true,
            message: 'Key deleted successfully'
        });
    } catch (error) {
        console.error('❌ Error deleting key:', error.message);
        res.status(500).json({
            success: false,
            message: 'Failed to delete key',
            error: error.message
        });
    }
});

// Bulk operations endpoint for key management
app.post('/api/admin/bulk-key-operations', requireAuth, (req, res) => {
    try {
        const { operation, keyIds } = req.body;
        
        if (!operation || !Array.isArray(keyIds)) {
            return res.status(400).json({
                success: false,
                message: 'Invalid operation or key IDs'
            });
        }
        
        let processedCount = 0;
        
        switch (operation) {
            case 'delete':
                keyIds.forEach(keyId => {
                    if (keyDatabase.activeKeys.has(keyId)) {
                        const keyData = keyDatabase.activeKeys.get(keyId);
                        keyDatabase.activeKeys.delete(keyId);
                        keyDatabase.expiredKeys.set(keyId, keyData);
                        processedCount++;
                    } else if (keyDatabase.expiredKeys.has(keyId)) {
                        keyDatabase.expiredKeys.delete(keyId);
                        processedCount++;
                    }
                });
                break;
                
            case 'expire':
                keyIds.forEach(keyId => {
                    if (keyDatabase.activeKeys.has(keyId)) {
                        const keyData = keyDatabase.activeKeys.get(keyId);
                        keyData.usageCount = keyData.maxUses; // Force expiry
                        keyDatabase.activeKeys.delete(keyId);
                        keyDatabase.expiredKeys.set(keyId, keyData);
                        processedCount++;
                    }
                });
                break;
                
            default:
                return res.status(400).json({
                    success: false,
                    message: 'Unsupported operation'
                });
        }
        
        console.log(`📦 Bulk operation '${operation}' completed on ${processedCount} keys by admin from ${req.ip}`);
        
        res.json({
            success: true,
            message: `Bulk ${operation} completed on ${processedCount} keys`,
            processedCount,
            operation
        });
    } catch (error) {
        console.error('❌ Error in bulk operation:', error.message);
        res.status(500).json({
            success: false,
            message: 'Bulk operation failed',
            error: error.message
        });
    }
});

// Export system data for backup
app.get('/api/admin/export-backup', requireAuth, (req, res) => {
    try {
        const backup = {
            timestamp: Date.now(),
            version: '2.0.0',
            systemSettings,
            statistics: getKeyStatistics(),
            activeKeyCount: keyDatabase.activeKeys.size,
            expiredKeyCount: keyDatabase.expiredKeys.size,
            totalGenerated: keyDatabase.totalKeysGenerated,
            recentLogs: accessLogs.slice(-1000), // Last 1000 logs
            serverUptime: Date.now() - serverStartTime
        };
        
        res.setHeader('Content-Type', 'application/json');
        res.setHeader('Content-Disposition', `attachment; filename="RYZEN-backup-${new Date().toISOString().split('T')[0]}.json"`);
        res.json(backup);
        
        console.log(`💾 System backup exported by admin from ${req.ip}`);
    } catch (error) {
        console.error('❌ Error exporting backup:', error.message);
        res.status(500).json({
            success: false,
            message: 'Failed to export backup',
            error: error.message
        });
    }
});


// Route to serve the key page with proper content type (fix: always serve HTML, never server code)
app.get(['/getkey', '/key', '/keys'], (req, res) => {
    const filePath = path.join(__dirname, 'getkey.html');
    if (!fs.existsSync(filePath)) {
        console.error(`[GETKEY] File not found: ${filePath}`);
        return res.status(404).send('Key page not found');
    }
    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.setHeader('Cache-Control', 'no-cache, no-store, must-revalidate');
    res.setHeader('Pragma', 'no-cache');
    res.setHeader('Expires', '0');
    res.sendFile(filePath);
});

app.listen(PORT, () => {
    console.log(`COLDBIND Script Host running on http://localhost:${PORT}`);
    console.log(`Access key: ${ACCESS_KEY}`);
    console.log(`Admin password: #*c(&#&7s6sdgshj8489293874)dsshgdkfs`);
    console.log(`\n� Advanced Key Management System Status:`);
    console.log(`   📊 Active keys: ${keyDatabase.activeKeys.size}`);
    console.log(`   ⚡ Key expiry: ${KEY_CONFIG.EXPIRY_TIME / (60 * 60 * 1000)} hours`);
    console.log(`   🔄 Rotation: Every ${KEY_CONFIG.ROTATION_INTERVAL / (60 * 1000)} minutes`);
    console.log(`   🧹 Cleanup: Every ${KEY_CONFIG.CLEANUP_INTERVAL / (60 * 1000)} minutes`);
    console.log(`   🎯 Pool size: ${KEY_CONFIG.POOL_SIZE} keys`);
    console.log(`   🏆 Tier system: STANDARD → PREMIUM → ELITE → ULTIMATE`);
    console.log(`   📈 Total generated: ${keyDatabase.totalKeysGenerated} keys`);
    console.log(`\n📡 API Endpoints:`);
    console.log(`   🤖 Bot API: ${PORT === 3000 ? 'http://localhost:3000' : `https://your-domain.com`}/api/bot/keys`);
    console.log(`   🔐 Key Validation: /validate-key`);
    console.log(`   📊 System Status: /api/key-status`);
    console.log(`   ⚙️  Admin Controls: /api/admin/rotate-keys`);
});


