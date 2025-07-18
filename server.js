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

// Persistent Key Storage System
const KEYS_FILE_PATH = path.join(__dirname, 'keys_storage.json');
const KEY_EXPIRY_TIME = 24 * 60 * 60 * 1000; // 24 hours in milliseconds
const KEYS_PER_BATCH = 20; // Generate 20 keys per batch

// Key storage structure: { key: string, createdAt: number, expiresAt: number }
let keyStorage = {
    keys: [],
    lastGeneration: 0
};

// Load keys from persistent storage
function loadKeysFromStorage() {
    try {
        if (fs.existsSync(KEYS_FILE_PATH)) {
            const data = fs.readFileSync(KEYS_FILE_PATH, 'utf8');
            keyStorage = JSON.parse(data);
            console.log(`📁 Loaded ${keyStorage.keys.length} keys from persistent storage`);
            
            // Clean up expired keys
            cleanupExpiredKeys();
        } else {
            console.log('📁 No persistent storage found, creating new key storage');
            keyStorage = {
                keys: [],
                lastGeneration: 0
            };
        }
    } catch (error) {
        console.error('❌ Error loading keys from storage:', error.message);
        keyStorage = {
            keys: [],
            lastGeneration: 0
        };
    }
}

// Save keys to persistent storage
function saveKeysToStorage() {
    try {
        fs.writeFileSync(KEYS_FILE_PATH, JSON.stringify(keyStorage, null, 2));
        console.log(`💾 Saved ${keyStorage.keys.length} keys to persistent storage`);
    } catch (error) {
        console.error('❌ Error saving keys to storage:', error.message);
    }
}

// Clean up expired keys
function cleanupExpiredKeys() {
    const now = Date.now();
    const beforeCount = keyStorage.keys.length;
    
    keyStorage.keys = keyStorage.keys.filter(keyData => {
        return keyData.expiresAt > now;
    });
    
    const expiredCount = beforeCount - keyStorage.keys.length;
    if (expiredCount > 0) {
        console.log(`🧹 Cleaned up ${expiredCount} expired keys`);
        saveKeysToStorage();
    }
}

// Generate a single key with metadata
function generateSingleKey() {
    const prefixes = ['AG_', 'ARCGG_', 'ARC_', 'AG_PREMIUM_', 'AG_ELITE_', 'AG_VIP_', 'AG_ULTIMATE_', 'AG_MASTER_', 'AG_LEGEND_', 'AG_ALPHA_', 'AG_BETA_', 'AG_GAMMA_', 'AG_DELTA_', 'AG_OMEGA_'];
    const suffixes = ['_2025', '_KEY', '_ACCESS', '_PREMIUM', '_EXCLUSIVE', '_PRO', '_ELITE', '_MASTER', '_LEGEND', '_VIP', '_ULTIMATE', '_ALPHA', '_BETA', '_GAMMA', '_DELTA', '_OMEGA'];
    
    const prefix = prefixes[Math.floor(Math.random() * prefixes.length)];
    const suffix = suffixes[Math.floor(Math.random() * suffixes.length)];
    const randomPart = Math.random().toString(36).substring(2, 12).toUpperCase();
    const key = `${prefix}${randomPart}${suffix}`;
    
    const now = Date.now();
    return {
        key: key,
        createdAt: now,
        expiresAt: now + KEY_EXPIRY_TIME
    };
}

// Generate new batch of keys
function generateNewKeyBatch() {
    const newKeys = [];
    for (let i = 0; i < KEYS_PER_BATCH; i++) {
        newKeys.push(generateSingleKey());
    }
    
    keyStorage.keys.push(...newKeys);
    keyStorage.lastGeneration = Date.now();
    
    saveKeysToStorage();
    
    console.log(`🔑 Generated ${newKeys.length} new keys (Total: ${keyStorage.keys.length})`);
    return newKeys;
}

// Get all valid (non-expired) keys
function getValidKeys() {
    cleanupExpiredKeys();
    return keyStorage.keys.map(keyData => keyData.key);
}

// Check if we need more keys and generate them
function ensureAdequateKeys() {
    const validKeys = getValidKeys();
    const minimumKeys = 10; // Always maintain at least 10 valid keys
    
    if (validKeys.length < minimumKeys) {
        console.log(`⚠️ Low key count (${validKeys.length}), generating more keys...`);
        generateNewKeyBatch();
    }
}

// Initialize the persistent key system
function initializePersistentKeys() {
    loadKeysFromStorage();
    
    // If no keys exist, generate initial batch
    if (keyStorage.keys.length === 0) {
        console.log('� No existing keys found, generating initial batch...');
        generateNewKeyBatch();
    } else {
        // Clean up expired keys and check if we need more
        ensureAdequateKeys();
    }
    
    console.log(`✅ Key system initialized with ${getValidKeys().length} valid keys`);
}

// Function to validate a key
function isValidKey(key) {
    cleanupExpiredKeys();
    return keyStorage.keys.some(keyData => keyData.key === key);
}

// Initialize keys on startup
initializePersistentKeys();

// Set up automatic key maintenance every hour
setInterval(() => {
    console.log('🔄 Running scheduled key maintenance...');
    cleanupExpiredKeys();
    ensureAdequateKeys();
}, 60 * 60 * 1000); // Check every hour



// Middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(express.static('public'));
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

// Raw script access for Roblox loadstring (now with obfuscation)
app.get('/raw/:repo/:filename', (req, res) => {
    const { key } = req.query;
    const { repo, filename } = req.params;
    const userAgent = req.get('User-Agent') || '';
    
    console.log(`[RAW] Request from ${req.ip} for ${repo}/${filename}`);
    console.log(`[RAW] User-Agent: ${userAgent}`);
    console.log(`[RAW] Key provided: ${key ? 'Yes' : 'No'}`);
    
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

// Key validation endpoint for hub system
app.get('/validate-key', (req, res) => {
    const { key, gameId } = req.query;
    
    console.log(`[KEY-VALIDATION] Request from ${req.ip}`);
    console.log(`[KEY-VALIDATION] User-Agent: ${req.get('User-Agent') || 'None'}`);
    console.log(`[KEY-VALIDATION] Key: ${key ? key.substring(0, 8) + '...' : 'None'}`);
    console.log(`[KEY-VALIDATION] Game ID: ${gameId || 'None'}`);
    
    // Check if key is provided
    if (!key) {
        console.log(`[KEY-VALIDATION] No key provided`);
        res.setHeader('Content-Type', 'text/plain');
        res.setHeader('Access-Control-Allow-Origin', '*');
        return res.send('INVALID');
    }
    
    // Validate the key
    if (isValidKey(key)) {
        console.log(`[KEY-VALIDATION] Valid key accepted`);
        res.setHeader('Content-Type', 'text/plain');
        res.setHeader('Access-Control-Allow-Origin', '*');
        res.send('VALID');
    } else {
        console.log(`[KEY-VALIDATION] Invalid key rejected`);
        res.setHeader('Content-Type', 'text/plain');
        res.setHeader('Access-Control-Allow-Origin', '*');
        res.send('INVALID');
    }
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

// Bot API endpoint to get fresh keys
app.get('/api/bot/keys', (req, res) => {
    const { botToken } = req.query;
    
    // Simple bot authentication - you can make this more secure
    if (botToken !== 'BOT_SECRET_TOKEN_2025') {
        return res.status(403).json({ success: false, message: 'Unauthorized' });
    }
    
    // Clean up expired keys and ensure we have enough
    cleanupExpiredKeys();
    ensureAdequateKeys();
    
    const validKeys = getValidKeys();
    
    res.json({
        success: true,
        keys: validKeys,
        totalKeys: validKeys.length,
        lastGeneration: keyStorage.lastGeneration,
        keyStatus: 'active',
        expiryTime: KEY_EXPIRY_TIME,
        message: 'Keys refresh every 24 hours'
    });
});

// Manual key generation endpoint (admin only)
app.post('/api/admin/generate-keys', requireAuth, (req, res) => {
    const { count } = req.body;
    const keyCount = Math.min(Math.max(parseInt(count) || KEYS_PER_BATCH, 1), 50); // Between 1-50 keys
    
    const newKeys = [];
    for (let i = 0; i < keyCount; i++) {
        newKeys.push(generateSingleKey());
    }
    
    keyStorage.keys.push(...newKeys);
    keyStorage.lastGeneration = Date.now();
    saveKeysToStorage();
    
    console.log(`🔄 Manual key generation: ${keyCount} new keys generated`);
    
    res.json({
        success: true,
        message: `${keyCount} keys generated successfully`,
        newKeys: newKeys.map(k => k.key),
        totalKeys: keyStorage.keys.length
    });
});

// Get detailed key information (admin only)
app.get('/api/admin/key-details', requireAuth, (req, res) => {
    cleanupExpiredKeys();
    
    const now = Date.now();
    const keyDetails = keyStorage.keys.map(keyData => ({
        key: keyData.key,
        createdAt: new Date(keyData.createdAt).toLocaleString(),
        expiresAt: new Date(keyData.expiresAt).toLocaleString(),
        timeUntilExpiry: keyData.expiresAt - now,
        isExpired: keyData.expiresAt <= now
    }));
    
    res.json({
        success: true,
        keys: keyDetails,
        totalKeys: keyDetails.length,
        validKeys: keyDetails.filter(k => !k.isExpired).length,
        expiredKeys: keyDetails.filter(k => k.isExpired).length
    });
});

// Get key system status
app.get('/api/key-status', (req, res) => {
    cleanupExpiredKeys();
    
    const validKeys = getValidKeys();
    const now = Date.now();
    
    // Calculate average time until expiry
    const avgExpiryTime = keyStorage.keys.length > 0 
        ? keyStorage.keys.reduce((sum, key) => sum + (key.expiresAt - now), 0) / keyStorage.keys.length
        : 0;
    
    res.json({
        success: true,
        totalKeys: validKeys.length,
        keySystemType: 'active',
        lastGeneration: keyStorage.lastGeneration,
        averageTimeUntilExpiry: Math.max(avgExpiryTime, 0),
        keyExpiryTime: KEY_EXPIRY_TIME,
        status: validKeys.length > 0 ? 'Active' : 'No Valid Keys',
        message: 'Keys refresh every 24 hours'
    });
});

app.listen(PORT, () => {
    console.log(`COLDBIND Script Host running on http://localhost:${PORT}`);
    console.log(`Access key: ${ACCESS_KEY}`);
    console.log(`Admin password: #*c(&#&7s6sdgshj8489293874)dsshgdkfs`);
    console.log(`🔑 Key System Status:`);
    console.log(`   - Total valid keys: ${getValidKeys().length}`);
    console.log(`   - Key expiry time: 24 hours per key`);
    console.log(`   - Storage file: ${KEYS_FILE_PATH}`);
    console.log(`   - Keys saved to disk for persistence`);
    console.log(`📡 Bot API: ${PORT === 3000 ? 'http://localhost:3000' : `https://your-domain.com`}/api/bot/keys`);
});
