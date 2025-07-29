<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Get Your Script Key - DUNE Hub</title>
    <link rel="stylesheet" href="styles.css">
    <link href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.0.0/css/all.min.css" rel="stylesheet">
    <link href="https://fonts.googleapis.com/css2?family=SF+Pro+Display:wght@300;400;500;600;700&family=SF+Mono:wght@300;400;500&display=swap" rel="stylesheet">
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        body {
            font-family: -apple-system, BlinkMacSystemFont, 'SF Pro Display', 'Segoe UI', Roboto, sans-serif;
            background: linear-gradient(135deg, rgba(255, 192, 203, 0.1) 0%, rgba(255, 255, 255, 0.8) 100%);
            backdrop-filter: blur(20px);
            min-height: 100vh;
            color: #1d1d1f;
            overflow-x: hidden;
            position: relative;
        }

        .container {
            position: relative;
            z-index: 1;
        }

        .key-container {
            max-width: 1400px;
            margin: 20px auto;
            padding: 40px;
            background: rgba(255, 255, 255, 0.95);
            border-radius: 20px;
            backdrop-filter: blur(40px);
            border: 1px solid rgba(245, 191, 243, 0.3);
            text-align: center;
            position: relative;
            box-shadow: 
                0 20px 60px rgba(245, 191, 243, 0.2),
                0 8px 25px rgba(0, 0, 0, 0.1),
                inset 0 1px 0 rgba(255, 255, 255, 0.8);
            overflow: hidden;
        }

        .key-container::before {
            content: '';
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            bottom: 0;
            background: linear-gradient(135deg, 
                rgba(245, 191, 243, 0.1) 0%, 
                rgba(255, 255, 255, 0.8) 25%, 
                rgba(245, 191, 243, 0.05) 50%,
                rgba(255, 255, 255, 0.8) 75%,
                rgba(245, 191, 243, 0.1) 100%);
            border-radius: 20px;
            z-index: -2;
            animation: liquidGlow 10s ease-in-out infinite;
        }

        .key-container::after {
            content: '';
            position: absolute;
            top: -1px;
            left: -1px;
            right: -1px;
            bottom: -1px;
            background: linear-gradient(45deg, 
                rgba(245, 191, 243, 0.6), 
                rgba(255, 255, 255, 0.8), 
                rgba(245, 191, 243, 0.4), 
                rgba(255, 255, 255, 0.8),
                rgba(245, 191, 243, 0.6));
            border-radius: 20px;
            z-index: -3;
            animation: borderFlow 8s linear infinite;
        }

        @keyframes liquidGlow {
            0%, 100% { opacity: 0.6; transform: scale(1); }
            50% { opacity: 0.8; transform: scale(1.01); }
        }

        @keyframes borderFlow {
            0% { transform: rotate(0deg); }
            100% { transform: rotate(360deg); }
        }

        .key-header {
            margin-bottom: 40px;
        }

        .header-content {
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            gap: 30px;
        }

        .banner-image {
            width: 100%;
            max-width: 800px;
            height: auto;
            border-radius: 16px;
            box-shadow: 
                0 20px 40px rgba(245, 191, 243, 0.3),
                0 8px 25px rgba(0, 0, 0, 0.1);
            transition: all 0.4s cubic-bezier(0.175, 0.885, 0.32, 1.275);
        }

        .banner-image:hover {
            transform: translateY(-5px) scale(1.02);
            box-shadow: 
                0 25px 50px rgba(245, 191, 243, 0.4),
                0 12px 30px rgba(0, 0, 0, 0.15);
        }

        .logo-container {
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 20px;
        }

        .key-header h1 {
            color: #1d1d1f;
            font-size: 3.2rem;
            margin: 0;
            font-weight: 700;
            letter-spacing: -0.5px;
            background: linear-gradient(135deg, #1d1d1f 0%, #6b7280 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
            text-align: center;
        }

        .key-header p {
            color: #6b7280;
            font-size: 1.3rem;
            margin-top: 8px;
            font-weight: 400;
            text-align: center;
        }

        .main-content {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 40px;
            align-items: start;
        }

        .left-section {
            display: flex;
            flex-direction: column;
            gap: 25px;
        }

        .right-section {
            display: flex;
            flex-direction: column;
            gap: 25px;
        }

        .key-section {
            margin: 0;
            padding: 30px;
            background: rgba(15, 10, 25, 0.5);
            border-radius: 22px;
            border: 1px solid rgba(236, 72, 153, 0.15);
            position: relative;
            backdrop-filter: blur(40px);
            box-shadow: 
                0 20px 50px rgba(0, 0, 0, 0.3),
                0 8px 25px rgba(236, 72, 153, 0.1),
                inset 0 1px 0 rgba(255, 255, 255, 0.12),
                inset 0 -1px 0 rgba(236, 72, 153, 0.08);
            overflow: hidden;
            transition: all 0.4s cubic-bezier(0.175, 0.885, 0.32, 1.275);
        }

        .key-section:hover {
            transform: translateY(-5px);
            border-color: rgba(236, 72, 153, 0.25);
            box-shadow: 
                0 25px 60px rgba(0, 0, 0, 0.4),
                0 15px 35px rgba(236, 72, 153, 0.15),
                inset 0 1px 0 rgba(255, 255, 255, 0.15),
                inset 0 -1px 0 rgba(236, 72, 153, 0.12);
        }

        .key-section::before {
            content: '';
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            height: 2px;
            background: linear-gradient(90deg, 
                transparent, 
                rgba(236, 72, 153, 0.6), 
                rgba(244, 114, 182, 0.4),
                rgba(236, 72, 153, 0.6),
                transparent);
            border-radius: 22px 22px 0 0;
        }

        .key-section h3 {
            color: #ffffff;
            margin-bottom: 25px;
            font-size: 1.4rem;
            text-shadow: 0 2px 4px rgba(0, 0, 0, 0.3);
            font-weight: 500;
        }

        .key-display {
            background: rgba(10, 10, 15, 0.8);
            border: 1px solid rgba(255, 255, 255, 0.1);
            border-radius: 16px;
            padding: 25px;
            margin: 25px 0;
            font-family: 'Fira Code', 'Courier New', monospace;
            font-size: 1.2rem;
            color: #ffffff;
            word-break: break-all;
            min-height: 70px;
            display: flex;
            align-items: center;
            justify-content: center;
            position: relative;
            box-shadow: 
                0 10px 25px rgba(0, 0, 0, 0.3),
                inset 0 1px 0 rgba(255, 255, 255, 0.1);
            transition: all 0.3s ease;
            backdrop-filter: blur(20px);
        }

        .key-display:hover {
            box-shadow: 
                0 15px 35px rgba(0, 0, 0, 0.4),
                0 0 20px rgba(120, 119, 198, 0.3),
                inset 0 1px 0 rgba(255, 255, 255, 0.15);
            border-color: rgba(120, 119, 198, 0.3);
        }

        .get-key-btn {
            background: linear-gradient(135deg, rgba(236, 72, 153, 0.9) 0%, rgba(244, 114, 182, 0.9) 100%);
            color: white;
            border: none;
            padding: 20px 45px;
            font-size: 1.1rem;
            border-radius: 18px;
            cursor: pointer;
            transition: all 0.4s cubic-bezier(0.175, 0.885, 0.32, 1.275);
            display: inline-flex;
            align-items: center;
            gap: 12px;
            margin: 20px;
            position: relative;
            overflow: hidden;
            box-shadow: 
                0 15px 35px rgba(0, 0, 0, 0.4),
                0 0 25px rgba(236, 72, 153, 0.4),
                inset 0 1px 0 rgba(255, 255, 255, 0.15);
            font-weight: 600;
            text-transform: uppercase;
            letter-spacing: 0.8px;
            backdrop-filter: blur(25px);
            border: 1px solid rgba(236, 72, 153, 0.3);
        }

        .get-key-btn::before {
            content: '';
            position: absolute;
            top: 0;
            left: -100%;
            width: 100%;
            height: 100%;
            background: linear-gradient(90deg, transparent, rgba(255, 255, 255, 0.25), transparent);
            transition: left 0.6s;
        }

        .get-key-btn:hover::before {
            left: 100%;
        }

        .get-key-btn:hover {
            background: linear-gradient(135deg, rgba(244, 114, 182, 0.95) 0%, rgba(236, 72, 153, 0.95) 100%);
            transform: translateY(-4px) scale(1.02);
            box-shadow: 
                0 20px 45px rgba(0, 0, 0, 0.5),
                0 0 35px rgba(236, 72, 153, 0.6),
                inset 0 1px 0 rgba(255, 255, 255, 0.2);
        }

        .get-key-btn:active {
            transform: translateY(-2px) scale(1.01);
        }

        .get-key-btn:disabled {
            background: linear-gradient(135deg, rgba(60, 60, 70, 0.6) 0%, rgba(50, 50, 60, 0.6) 100%);
            cursor: not-allowed;
            transform: none;
            box-shadow: 0 8px 20px rgba(0, 0, 0, 0.3);
        }

        .copy-btn {
            background: linear-gradient(135deg, rgba(75, 85, 99, 0.9) 0%, rgba(55, 65, 81, 0.9) 100%);
            color: white;
            border: none;
            padding: 16px 32px;
            border-radius: 14px;
            cursor: pointer;
            margin-left: 15px;
            transition: all 0.4s cubic-bezier(0.175, 0.885, 0.32, 1.275);
            box-shadow: 
                0 10px 25px rgba(0, 0, 0, 0.3),
                0 0 15px rgba(75, 85, 99, 0.2);
            font-weight: 500;
            position: relative;
            overflow: hidden;
            backdrop-filter: blur(20px);
            border: 1px solid rgba(255, 255, 255, 0.1);
        }

        .copy-btn::before {
            content: '';
            position: absolute;
            top: 0;
            left: -100%;
            width: 100%;
            height: 100%;
            background: linear-gradient(90deg, transparent, rgba(255, 255, 255, 0.2), transparent);
            transition: left 0.6s;
        }

        .copy-btn:hover::before {
            left: 100%;
        }

        .copy-btn:hover {
            background: linear-gradient(135deg, rgba(99, 102, 241, 0.9) 0%, rgba(79, 70, 229, 0.9) 100%);
            transform: translateY(-3px);
            box-shadow: 
                0 15px 35px rgba(0, 0, 0, 0.4),
                0 0 25px rgba(99, 102, 241, 0.3);
        }

        .status-indicator {
            display: inline-block;
            width: 12px;
            height: 12px;
            border-radius: 50%;
            margin-right: 10px;
            box-shadow: 0 0 10px currentColor;
            animation: statusPulse 2s infinite;
        }

        @keyframes statusPulse {
            0%, 100% { opacity: 1; transform: scale(1); }
            50% { opacity: 0.7; transform: scale(1.1); }
        }

        .status-online { 
            background: #4ade80;
            box-shadow: 0 0 15px #4ade80, 0 0 30px rgba(74, 222, 128, 0.3);
        }
        .status-offline { 
            background: #ef4444;
            box-shadow: 0 0 15px #ef4444, 0 0 30px rgba(239, 68, 68, 0.3);
        }
        .status-loading { 
            background: #f59e0b;
            box-shadow: 0 0 15px #f59e0b, 0 0 30px rgba(245, 158, 11, 0.3);
        }

        @keyframes pulse {
            0%, 100% { opacity: 1; transform: scale(1); }
            50% { opacity: 0.7; transform: scale(1.1); }
        }

        .info-grid {
            display: grid;
            grid-template-columns: repeat(2, 1fr);
            gap: 25px;
            margin: 0;
        }

        .info-card {
            background: rgba(15, 10, 25, 0.5);
            padding: 25px;
            border-radius: 20px;
            border: 1px solid rgba(236, 72, 153, 0.12);
            backdrop-filter: blur(35px);
            transition: all 0.4s cubic-bezier(0.175, 0.885, 0.32, 1.275);
            position: relative;
            overflow: hidden;
            box-shadow: 
                0 15px 35px rgba(0, 0, 0, 0.25),
                0 5px 15px rgba(236, 72, 153, 0.08),
                inset 0 1px 0 rgba(255, 255, 255, 0.12);
        }

        .info-card::before {
            content: '';
            position: absolute;
            top: 0;
            left: -100%;
            width: 100%;
            height: 100%;
            background: linear-gradient(90deg, transparent, rgba(236, 72, 153, 0.15), transparent);
            transition: left 0.6s;
        }

        .info-card:hover::before {
            left: 100%;
        }

        .info-card:hover {
            transform: translateY(-10px) scale(1.02);
            border-color: rgba(236, 72, 153, 0.3);
            box-shadow: 
                0 25px 50px rgba(0, 0, 0, 0.4),
                0 0 30px rgba(236, 72, 153, 0.25),
                inset 0 1px 0 rgba(255, 255, 255, 0.18);
        }

        .info-card h3 {
            color: #ffffff;
            margin-bottom: 15px;
            display: flex;
            align-items: center;
            gap: 10px;
            font-size: 1.2rem;
            text-shadow: 0 2px 4px rgba(0, 0, 0, 0.3);
            font-weight: 500;
        }

        .info-card p {
            color: #b0b0b0;
            margin: 0;
            line-height: 1.7;
            font-size: 0.95rem;
        }

        .script-example {
            background: rgba(10, 10, 15, 0.9);
            border: 1px solid rgba(255, 255, 255, 0.1);
            border-radius: 16px;
            padding: 25px;
            margin: 25px 0;
            font-family: 'Fira Code', 'Courier New', monospace;
            color: #ffffff;
            text-align: left;
            overflow-x: auto;
            position: relative;
            box-shadow: 
                0 15px 35px rgba(0, 0, 0, 0.3),
                inset 0 1px 0 rgba(255, 255, 255, 0.1);
            backdrop-filter: blur(20px);
        }

        .script-example::before {
            content: '';
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            height: 2px;
            background: linear-gradient(90deg, 
                rgba(120, 119, 198, 0.6), 
                rgba(255, 255, 255, 0.3), 
                rgba(120, 119, 198, 0.6));
            border-radius: 16px 16px 0 0;
        }

        .loading-spinner {
            display: inline-block;
            width: 20px;
            height: 20px;
            border: 3px solid rgba(255, 255, 255, 0.2);
            border-top: 3px solid #ffffff;
            border-radius: 50%;
            animation: spin 1s linear infinite;
        }

        @keyframes spin {
            0% { transform: rotate(0deg); }
            100% { transform: rotate(360deg); }
        }

        .error-message {
            background: rgba(239, 68, 68, 0.15);
            border: 1px solid rgba(239, 68, 68, 0.3);
            color: #fca5a5;
            padding: 18px;
            border-radius: 14px;
            margin: 20px 0;
            box-shadow: 0 10px 25px rgba(239, 68, 68, 0.2);
            backdrop-filter: blur(20px);
        }

        .success-message {
            background: rgba(74, 222, 128, 0.15);
            border: 1px solid rgba(74, 222, 128, 0.3);
            color: #86efac;
            padding: 18px;
            border-radius: 14px;
            margin: 20px 0;
            box-shadow: 0 10px 25px rgba(74, 222, 128, 0.2);
            backdrop-filter: blur(20px);
        }

        .key-stats {
            display: flex;
            justify-content: space-around;
            margin: 20px 0;
            flex-wrap: wrap;
            gap: 20px;
        }

        .stat-item {
            text-align: center;
            padding: 18px;
            background: rgba(25, 25, 30, 0.6);
            border-radius: 14px;
            border: 1px solid rgba(255, 255, 255, 0.08);
            min-width: 110px;
            transition: all 0.4s cubic-bezier(0.175, 0.885, 0.32, 1.275);
            backdrop-filter: blur(20px);
            box-shadow: 
                0 8px 20px rgba(0, 0, 0, 0.2),
                inset 0 1px 0 rgba(255, 255, 255, 0.1);
        }

        .stat-item:hover {
            background: rgba(120, 119, 198, 0.15);
            transform: translateY(-3px);
            box-shadow: 
                0 12px 25px rgba(0, 0, 0, 0.3),
                0 0 20px rgba(120, 119, 198, 0.2);
            border-color: rgba(120, 119, 198, 0.3);
        }

        .stat-value {
            font-size: 1.6rem;
            font-weight: 600;
            color: #ffffff;
            text-shadow: 0 2px 4px rgba(0, 0, 0, 0.3);
            margin-bottom: 5px;
        }

        .stat-label {
            color: #b0b0b0;
            font-size: 0.85rem;
            text-transform: uppercase;
            letter-spacing: 0.5px;
            font-weight: 500;
        }

        /* Remove old glowing particles background effect */

        /* Responsive design */
        @media (max-width: 1200px) {
            .main-content {
                grid-template-columns: 1fr;
                gap: 25px;
            }
        }

        @media (max-width: 768px) {
            .key-container {
                margin: 15px;
                padding: 25px;
            }
            
            .key-header h1 {
                font-size: 2.3rem;
            }
            
            .header-content {
                flex-direction: column;
                gap: 20px;
            }
            
            .arc-logo {
                width: 60px;
                height: 60px;
            }
            
            .info-grid {
                grid-template-columns: 1fr;
            }
            
            .key-stats {
                flex-direction: column;
                align-items: center;
            }

            .get-key-btn {
                padding: 16px 30px;
                font-size: 1rem;
            }
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="key-container">
            <div class="key-header">
                <div class="header-content">
                    <img src="https://i.imgur.com/r5uuk2d.png" alt="DUNE Banner" class="banner-image">
                    <div class="logo-container">
                        <div>
                            <h1><i class="fas fa-key"></i> DUNE Hub Keys</h1>
                            <p>Get your premium script access key</p>
                        </div>
                    </div>
                </div>
            </div>

            <div class="main-content">
                <div class="left-section">
                    <div class="key-section">
                        <h3>
                            <span class="status-indicator" id="systemStatus"></span>
                            System Status: <span id="statusText">Checking...</span>
                        </h3>
                        
                        <div class="key-stats" id="keyStats">
                            <div class="stat-item">
                                <div class="stat-value" id="availableKeys">-</div>
                                <div class="stat-label">Available Keys</div>
                            </div>
                            <div class="stat-item">
                                <div class="stat-value" id="totalGenerated">-</div>
                                <div class="stat-label">Total Generated</div>
                            </div>
                            <div class="stat-item">
                                <div class="stat-value" id="systemUptime">-</div>
                                <div class="stat-label">System Health</div>
                            </div>
                        </div>

                        <button class="get-key-btn" id="getKeyBtn" onclick="getNewKey()">
                            <i class="fas fa-key"></i>
                            Generate New Key
                        </button>

                        <div class="key-display" id="keyDisplay">
                            Click "Generate New Key" to get your access key
                        </div>

                        <button class="copy-btn" id="copyBtn" onclick="copyKey()" style="display: none;">
                            <i class="fas fa-copy"></i>
                            Copy Key
                        </button>
                    </div>

                    <div class="key-section">
                        <h3><i class="fas fa-code"></i> Script Example</h3>
                        <div class="script-example">
<span style="color: #6a9955;">-- DUNE Hub Script with Key</span>
<span style="color: #569cd6;">script_key</span> = <span style="color: #d69e2e;">"YOUR_KEY_HERE"</span>;
(<span style="color: #569cd6;">loadstring</span> <span style="color: #c586c0;">or</span> <span style="color: #569cd6;">load</span>)(<span style="color: #569cd6;">game</span>:<span style="color: #dcdcaa;">HttpGet</span>(<span style="color: #d69e2e;">"https://dune-secure-loader.onrender.com/raw/dune.hub/Hub.lua?key=U2VjdXJlQXV0aEtleQ"</span>))()
                        </div>
                        <p style="color: #ccc; font-size: 0.9rem; margin-top: 10px;">
                            Replace "YOUR_KEY_HERE" with the key you generated above
                        </p>
                    </div>
                </div>

                <div class="right-section">
                    <div class="info-grid">
                        <div class="info-card">
                            <h3><i class="fas fa-info-circle"></i> How to Use</h3>
                            <p>1. Click "Generate New Key" above<br>
                            2. Copy your unique access key<br>
                            3. Paste it into your script when prompted<br>
                            4. Enjoy premium features!</p>
                        </div>

                        <div class="info-card">
                            <h3><i class="fas fa-shield-alt"></i> Key Features</h3>
                            <p>• Advanced encryption security<br>
                            • Multi-tier access levels<br>
                            • Automatic rotation system<br>
                            • Real-time validation</p>
                        </div>

                        <div class="info-card">
                            <h3><i class="fas fa-clock"></i> Key Duration</h3>
                            <p>• Keys expire after 8 hours<br>
                            • Up to 50 uses per key<br>
                            • Generate unlimited new keys<br>
                            • No rate limiting for users</p>
                        </div>

                        <div class="info-card">
                            <h3><i class="fas fa-gamepad"></i> Supported Games</h3>
                            <p>• 99 Nights in Forest<br>
                            • DIG Game<br>
                            • Grow A Garden<br>
                            • Universal Aimbot</p>
                        </div>
                    </div>
                </div>
            </div>

            <div style="margin-top: 30px; color: #808080; font-size: 0.9rem; opacity: 0.8;">
                <p><i class="fas fa-lock"></i> Secure • <i class="fas fa-sync"></i> Always Updated • <i class="fas fa-rocket"></i> High Performance</p>
            </div>
        </div>
    </div>

    <script>
        let currentKey = '';
        let systemData = null;

        // Initialize page
        document.addEventListener('DOMContentLoaded', function() {
            checkSystemStatus();
            // Auto-refresh system status every 30 seconds
            setInterval(checkSystemStatus, 30000);
        });

        async function checkSystemStatus() {
            try {
                const response = await fetch('/api/key-status');
                if (response.ok) {
                    systemData = await response.json();
                    updateSystemDisplay();
                } else {
                    throw new Error('Failed to fetch system status');
                }
            } catch (error) {
                console.error('Error checking system status:', error);
                updateSystemDisplay(false);
            }
        }

        function updateSystemDisplay(isOnline = true) {
            const statusIndicator = document.getElementById('systemStatus');
            const statusText = document.getElementById('statusText');
            const availableKeys = document.getElementById('availableKeys');
            const totalGenerated = document.getElementById('totalGenerated');
            const systemUptime = document.getElementById('systemUptime');

            if (isOnline && systemData) {
                statusIndicator.className = 'status-indicator status-online';
                statusText.textContent = systemData.system.status.charAt(0).toUpperCase() + systemData.system.status.slice(1);
                availableKeys.textContent = systemData.system.activeKeys;
                totalGenerated.textContent = systemData.system.totalGenerated;
                systemUptime.textContent = systemData.system.poolSize + ' pool';
            } else {
                statusIndicator.className = 'status-indicator status-offline';
                statusText.textContent = 'Offline';
                availableKeys.textContent = '0';
                totalGenerated.textContent = 'N/A';
                systemUptime.textContent = 'Down';
            }
        }

        async function getNewKey() {
            const getKeyBtn = document.getElementById('getKeyBtn');
            const keyDisplay = document.getElementById('keyDisplay');
            const copyBtn = document.getElementById('copyBtn');

            // Disable button and show loading
            getKeyBtn.disabled = true;
            getKeyBtn.innerHTML = '<span class="loading-spinner"></span> Generating...';
            keyDisplay.innerHTML = '<span class="loading-spinner"></span> Generating your premium key...';
            copyBtn.style.display = 'none';

            try {
                const response = await fetch('/api/get-user-key', {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json'
                    },
                    body: JSON.stringify({
                        requestType: 'web_user',
                        userAgent: navigator.userAgent,
                        timestamp: Date.now()
                    })
                });

                if (response.ok) {
                    const data = await response.json();
                    if (data.success && data.key) {
                        currentKey = data.key;
                        keyDisplay.textContent = currentKey;
                        copyBtn.style.display = 'inline-block';
                        showMessage('Key generated successfully!', 'success');
                        
                        // Update stats if available
                        if (data.stats) {
                            document.getElementById('availableKeys').textContent = data.stats.activeKeys;
                            document.getElementById('totalGenerated').textContent = data.stats.totalGenerated;
                        }
                    } else {
                        throw new Error(data.message || 'Failed to generate key');
                    }
                } else {
                    throw new Error('Server error');
                }
            } catch (error) {
                console.error('Error getting key:', error);
                keyDisplay.textContent = 'Error generating key. Please try again.';
                showMessage('Failed to generate key: ' + error.message, 'error');
            } finally {
                // Re-enable button
                getKeyBtn.disabled = false;
                getKeyBtn.innerHTML = '<i class="fas fa-key"></i> Generate New Key';
            }
        }

        function copyKey() {
            if (currentKey) {
                navigator.clipboard.writeText(currentKey).then(function() {
                    const copyBtn = document.getElementById('copyBtn');
                    const originalText = copyBtn.innerHTML;
                    copyBtn.innerHTML = '<i class="fas fa-check"></i> Copied!';
                    copyBtn.style.background = 'linear-gradient(45deg, #4CAF50, #45a049)';
                    
                    setTimeout(function() {
                        copyBtn.innerHTML = originalText;
                        copyBtn.style.background = 'linear-gradient(45deg, #2196F3, #1976D2)';
                    }, 2000);
                    
                    showMessage('Key copied to clipboard!', 'success');
                }, function(err) {
                    console.error('Could not copy text: ', err);
                    showMessage('Failed to copy key to clipboard', 'error');
                });
            }
        }

        function showMessage(message, type) {
            // Remove existing messages
            const existingMessages = document.querySelectorAll('.error-message, .success-message');
            existingMessages.forEach(msg => msg.remove());

            // Create new message
            const messageDiv = document.createElement('div');
            messageDiv.className = type === 'error' ? 'error-message' : 'success-message';
            messageDiv.innerHTML = `<i class="fas fa-${type === 'error' ? 'exclamation-triangle' : 'check-circle'}"></i> ${message}`;
            
            // Insert after key display
            const keyDisplay = document.getElementById('keyDisplay');
            keyDisplay.parentNode.insertBefore(messageDiv, keyDisplay.nextSibling);

            // Auto-remove after 5 seconds
            setTimeout(() => {
                if (messageDiv.parentNode) {
                    messageDiv.remove();
                }
            }, 5000);
        }
    </script>
</body>
</html>
