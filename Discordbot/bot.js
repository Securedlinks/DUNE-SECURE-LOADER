const { Client, GatewayIntentBits, SlashCommandBuilder, REST, Routes, EmbedBuilder, ButtonBuilder, ButtonStyle, ActionRowBuilder } = require('discord.js');
const keepAlive = require('./keep_alive');
const https = require('https');
const http = require('http');

// Simple fetch replacement using built-in https module
function simpleFetch(url) {
    return new Promise((resolve, reject) => {
        const urlObj = new URL(url);
        const options = {
            hostname: urlObj.hostname,
            port: urlObj.port || (urlObj.protocol === 'https:' ? 443 : 80),
            path: urlObj.pathname + urlObj.search,
            method: 'GET',
            headers: {
                'User-Agent': 'RE-FACTOR-Bot/1.0'
            }
        };
        
        const client = urlObj.protocol === 'https:' ? https : http;
        
        const req = client.request(options, (res) => {
            let data = '';
            res.on('data', (chunk) => data += chunk);
            res.on('end', () => {
                try {
                    resolve({
                        ok: res.statusCode >= 200 && res.statusCode < 300,
                        status: res.statusCode,
                        json: () => Promise.resolve(JSON.parse(data)),
                        text: () => Promise.resolve(data)
                    });
                } catch (error) {
                    reject(error);
                }
            });
        });
        
        req.on('error', reject);
        req.end();
    });
}

// Server configuration
const SERVER_URL = process.env.SERVER_URL || 'https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com';
const BOT_TOKEN_AUTH = 'BOT_SECRET_TOKEN_2025';

// Dynamic keys storage
let availableKeys = [];
let lastKeyFetch = 0;
let lastServerKeyRotation = 0;
const KEY_FETCH_INTERVAL = 15 * 60 * 1000; // Check every 15 minutes instead of 1 hour

// Function to fetch fresh keys from server
async function fetchKeysFromServer() {
    try {
        console.log('🔑 Fetching fresh keys from server...');
        console.log('🌐 Server URL:', SERVER_URL);
        console.log('🔐 Bot Token:', BOT_TOKEN_AUTH);
        
        const fullUrl = `${SERVER_URL}/api/bot/keys?botToken=${BOT_TOKEN_AUTH}`;
        console.log('📡 Full request URL:', fullUrl);
        
        const response = await simpleFetch(fullUrl);
        
        console.log('📊 Response status:', response.status);
        console.log('✅ Response OK:', response.ok);
        
        if (!response.ok) {
            console.error('❌ Server responded with error:', response.status);
            const errorText = await response.text();
            console.error('❌ Error response body:', errorText);
            return false;
        }
        
        const data = await response.json();
        console.log('📦 Server response:', JSON.stringify(data, null, 2));
        
        if (data.success) {
            // Check if server keys have been rotated
            const serverLastRotation = data.lastRotation;
            if (lastServerKeyRotation !== 0 && serverLastRotation !== lastServerKeyRotation) {
                console.log('🔄 Server key rotation detected! Old keys invalidated.');
                console.log(`🕒 Previous rotation: ${new Date(lastServerKeyRotation).toLocaleString()}`);
                console.log(`🕒 New rotation: ${new Date(serverLastRotation).toLocaleString()}`);
            }
            
            availableKeys = data.keys;
            lastKeyFetch = Date.now();
            lastServerKeyRotation = serverLastRotation;
            
            console.log(`✅ Successfully fetched ${availableKeys.length} keys from server`);
            console.log(`🔑 Sample keys:`, availableKeys.slice(0, 3));
            console.log(`⏰ Next key rotation: ${new Date(data.nextRotation).toLocaleString()}`);
            
            // Calculate time until next rotation in a more readable format
            const timeUntilRotation = data.nextRotation - Date.now();
            const hoursLeft = Math.floor(timeUntilRotation / (1000 * 60 * 60));
            const minutesLeft = Math.floor((timeUntilRotation % (1000 * 60 * 60)) / (1000 * 60));
            console.log(`⏳ Time until rotation: ${hoursLeft}h ${minutesLeft}m`);
            
            return true;
        } else {
            console.error('❌ Failed to fetch keys from server:', data.message);
            return false;
        }
    } catch (error) {
        console.error('❌ Error fetching keys from server:', error.message);
        console.error('🔍 Full error:', error);
        return false;
    }
}

// Function to ensure we have fresh keys
async function ensureFreshKeys() {
    const now = Date.now();
    
    // Always fetch keys if we don't have any
    if (availableKeys.length === 0) {
        console.log('🔍 No keys available, fetching from server...');
        const success = await fetchKeysFromServer();
        if (!success) {
            // Only use fallback keys if we absolutely cannot reach the server
            console.log('❌ Server unreachable, using temporary fallback keys');
            availableKeys = [
                'RF_TEMP_FALLBACK_001',
                'RF_TEMP_FALLBACK_002', 
                'RF_TEMP_FALLBACK_003'
            ];
            console.log('⚠️ WARNING: Using fallback keys - these may not work in the script!');
        }
        return;
    }
    
    // Check if it's time to refresh keys (every 15 minutes)
    if (now - lastKeyFetch >= KEY_FETCH_INTERVAL) {
        console.log('🔄 15 minutes passed, checking for key updates...');
        const success = await fetchKeysFromServer();
        if (!success) {
            console.log('⚠️ Failed to fetch updated keys, keeping current keys');
        }
    }
}

// Function to force refresh keys (for manual testing)
async function forceRefreshKeys() {
    console.log('🔄 Force refreshing keys from server...');
    lastKeyFetch = 0; // Reset fetch time to force refresh
    await ensureFreshKeys();
}

// Load token from environment variable - DO NOT hardcode tokens!
const TOKEN = process.env.TOKEN;

if (!TOKEN) {
    console.error('❌ No Discord token found! Please set the TOKEN environment variable.');
    process.exit(1);
}

// Configure client with automatic reconnection
const client = new Client({ 
    intents: [
        GatewayIntentBits.Guilds,
        GatewayIntentBits.GuildMembers // Added for member join events
    ],
    // These options help keep the bot online by automatically reconnecting
    failIfNotExists: false,
    retryLimit: Infinity,
    waitGuildTimeout: 60000
});

const commands = [
    new SlashCommandBuilder().setName('secure').setDescription('RE:FACTOR Hub panel'),
    new SlashCommandBuilder().setName('dig').setDescription('Show DIG game status and information'),
    new SlashCommandBuilder().setName('grow').setDescription('Show GROW game status and information'),
    new SlashCommandBuilder().setName('aimbot').setDescription('Show Uni-Aimbot game status and information'),
    new SlashCommandBuilder().setName('keystatus').setDescription('Check key system status and rotation info'),
    new SlashCommandBuilder().setName('refreshkeys').setDescription('Manually refresh keys from server (admin only)')
];

client.once('ready', async () => {
    console.log(`✅ Bot online: ${client.user.tag}`);

    // Test server connection first
    try {
        console.log('🔍 Testing server connection...');
        const testResponse = await simpleFetch(`${SERVER_URL}/api/key-status`);
        if (testResponse.ok) {
            console.log('✅ Server connection successful');
        } else {
            console.log('⚠️ Server connection issue:', testResponse.status);
        }
    } catch (error) {
        console.error('❌ Server connection test failed:', error.message);
    }

    // Fetch fresh keys from server on startup
    await fetchKeysFromServer();

    const rest = new REST({ version: '10' }).setToken(TOKEN);

    await rest.put(
        Routes.applicationCommands(client.user.id),
        { body: commands.map(cmd => cmd.toJSON()) }
    );

    console.log('✅ Commands registered');
    
    // Set up automatic key fetching every 15 minutes
    setInterval(async () => {
        console.log('⏰ Scheduled key check...');
        await ensureFreshKeys();
    }, KEY_FETCH_INTERVAL);
    
    // Also check every 5 minutes for server key rotations (lighter check)
    setInterval(async () => {
        try {
            const statusResponse = await simpleFetch(`${SERVER_URL}/api/key-status`);
            if (statusResponse.ok) {
                const statusData = await statusResponse.json();
                
                // Check if server keys have rotated since our last fetch
                if (lastServerKeyRotation !== 0 && statusData.lastRotation !== lastServerKeyRotation) {
                    console.log('🚨 Server key rotation detected during routine check!');
                    console.log('🔄 Forcing immediate key refresh...');
                    await forceRefreshKeys();
                }
            }
        } catch (error) {
            console.log('⚠️ Routine key rotation check failed:', error.message);
        }
    }, 5 * 60 * 1000); // Every 5 minutes
});

// Auto-ban specific user when they join
client.on('guildMemberAdd', async (member) => {
    const bannedUserId = '492838183025901569';
    
    if (member.user.id === bannedUserId) {
        try {
            await member.ban({
                reason: 'Auto-ban: User on blacklist'
            });
            console.log(`🔨 Auto-banned user: ${member.user.tag} (${member.user.id})`);
        } catch (error) {
            console.error(`❌ Failed to auto-ban user ${member.user.tag}:`, error);
        }
    }
});

client.on('interactionCreate', async (interaction) => {
    try {
        if (interaction.isChatInputCommand()) {
            if (interaction.commandName === 'secure') {
                // Prevent duplicate responses
                if (interaction.replied || interaction.deferred) {
                    return;
                }
                
                // Send invisible reply to satisfy Discord requirement
                await interaction.reply({ 
                    content: 'Panel sent!', 
                    flags: 64 // MessageFlags.Ephemeral
                });
                  // Send the actual panel as a regular message to the channel
                const embed = new EmbedBuilder()
                    .setTitle('RE:FACTOR Hub Control Panel')
                    .setDescription('**RE:FACTOR Script Hub & Management System**\n**Key System Active**')
                    .setColor('#FFFFFF') // White color for glass theme
                    .addFields(
                        {
                            name: '🔑 Key System',
                            value: '• Get your authentication key below\n• Keys refresh every 24 hours\n• Use key to access all premium features',
                            inline: false
                        },
                        {
                            name: '� How to Use:',
                            value: '• Click "Get Key" to receive your key\n• Copy the key and use it in the script\n• Get a new key if yours stops working',
                            inline: false
                        }
                    )
                    .setFooter({ text: `RE:FACTOR Hub System` })
                    .setTimestamp();

                const row = new ActionRowBuilder()
                    .addComponents(
                        new ButtonBuilder()
                            .setCustomId('get_script')
                            .setLabel('Get Script')
                            .setStyle(ButtonStyle.Primary), // Glass effect through Primary style
                        new ButtonBuilder()
                            .setCustomId('key_system')
                            .setLabel('Get Key')
                            .setStyle(ButtonStyle.Success) // Green button to indicate it's active
                    );

                // Send as a regular channel message (not a reply)
                await interaction.channel.send({ embeds: [embed], components: [row] });
                return; // Ensure no other code runs after reply
            } else if (interaction.commandName === 'dig') {
                // Prevent duplicate responses
                if (interaction.replied || interaction.deferred) {
                    return;
                }
                
                // Send invisible reply to satisfy Discord requirement
                await interaction.reply({ 
                    content: 'DIG status sent!', 
                    flags: 64 // MessageFlags.Ephemeral
                });
                
                const embed = new EmbedBuilder()
                    .setTitle('DIG')
                    .setDescription('**Game Status Information**')
                    .setColor('#FFFFFF') // White color for glass theme
                    .addFields(
                        {
                            name: '🟢 Status',
                            value: 'Online',
                            inline: true
                        }
                    )
                    .setThumbnail('https://tr.rbxcdn.com/180DAY-38334daf4b8073ee8d3d9976dfc7bfe8/768/432/Image/Webp/noFilter')
                    .setFooter({ text: 'DIG Game Information' })
                    .setTimestamp();

                // Send as a regular channel message (not a reply)
                await interaction.channel.send({ embeds: [embed] });
                return;
            } else if (interaction.commandName === 'grow') {
                // Prevent duplicate responses
                if (interaction.replied || interaction.deferred) {
                    return;
                }
                
                // Send invisible reply to satisfy Discord requirement
                await interaction.reply({ 
                    content: 'GROW status sent!', 
                    flags: 64 // MessageFlags.Ephemeral
                });
                
                const embed = new EmbedBuilder()
                    .setTitle('GrowAGarden')
                    .setDescription('**Game Status Information**')
                    .setColor('#FFFFFF') // White color for glass theme
                    .addFields(
                        {
                            name: '🟢 Status',
                            value: 'Online',
                            inline: true
                        }
                    )
                    .setThumbnail('https://opplehouse.com/wp-content/uploads/2025/06/word-image-26390-1.png')
                    .setFooter({ text: 'GrowAGarden Game Information' })
                    .setTimestamp();

                // Send as a regular channel message (not a reply)
                await interaction.channel.send({ embeds: [embed] });
                return;
            } else if (interaction.commandName === 'aimbot') {
                // Prevent duplicate responses
                if (interaction.replied || interaction.deferred) {
                    return;
                }
                
                // Send invisible reply to satisfy Discord requirement
                await interaction.reply({ 
                    content: 'Uni-Aimbot status sent!', 
                    flags: 64 // MessageFlags.Ephemeral
                });
                
                const embed = new EmbedBuilder()
                    .setTitle('Uni-Aimbot')
                    .setDescription('**Game Status Information**')
                    .setColor('#FFFFFF') // White color for glass theme
                    .addFields(
                        {
                            name: '🟢 Status',
                            value: 'Online',
                            inline: true
                        }
                    )
                    .setThumbnail('https://scriptblox.com/images/script/3590992-1694391932343.webp')
                    .setFooter({ text: 'Uni-Aimbot Game Information' })
                    .setTimestamp();

                // Send as a regular channel message (not a reply)
                await interaction.channel.send({ embeds: [embed] });
                return;
            } else if (interaction.commandName === 'keystatus') {
                // Prevent duplicate responses
                if (interaction.replied || interaction.deferred) {
                    return;
                }
                
                try {
                    await interaction.deferReply({ flags: 64 }); // MessageFlags.Ephemeral
                    
                    // Get key status from server with timeout
                    const statusResponse = await Promise.race([
                        simpleFetch(`${SERVER_URL}/api/key-status`),
                        new Promise((_, reject) => setTimeout(() => reject(new Error('Timeout')), 3000))
                    ]);
                    
                    const statusData = await statusResponse.json();
                    
                    const hoursUntilRotation = Math.floor(statusData.timeUntilRotation / (1000 * 60 * 60));
                    const minutesUntilRotation = Math.floor((statusData.timeUntilRotation % (1000 * 60 * 60)) / (1000 * 60));
                    
                    const embed = new EmbedBuilder()
                        .setTitle('🔑 Key System Status')
                        .setDescription('**RE:FACTOR Key Information**')
                        .setColor('#00FF00')
                        .addFields(
                            {
                                name: '📊 System Status',
                                value: `• Status: ${statusData.rotationStatus}\n• Available Keys: ${statusData.totalKeys}\n• System: Online`,
                                inline: true
                            },
                            {
                                name: '⏰ Key Refresh',
                                value: `• Next Refresh: ${hoursUntilRotation}h ${minutesUntilRotation}m\n• Refresh Interval: Every 24 hours\n• Last Refresh: ${new Date(statusData.lastRotation).toLocaleString()}`,
                                inline: true
                            }
                        )
                        .setFooter({ text: 'Key System Status' })
                        .setTimestamp();
                    
                    await interaction.editReply({ embeds: [embed] });
                } catch (error) {
                    console.error('Error getting key status:', error.message);
                    try {
                        await interaction.editReply({
                            content: '❌ **Key System Unavailable**\n\nUnable to get key information. Please try again later.'
                        });
                    } catch (e) {
                        console.error('Failed to send error reply:', e.message);
                    }
                }
                return;
            } else if (interaction.commandName === 'refreshkeys') {
                // Prevent duplicate responses
                if (interaction.replied || interaction.deferred) {
                    return;
                }
                
                // Simple admin check (you can improve this)
                const adminUsers = ['YOUR_DISCORD_USER_ID']; // Replace with your Discord user ID
                if (!adminUsers.includes(interaction.user.id)) {
                    await interaction.reply({
                        content: '❌ **Access Denied**\n\nThis command is for administrators only.',
                        flags: 64 // MessageFlags.Ephemeral
                    });
                    return;
                }
                
                try {
                    await interaction.deferReply({ flags: 64 }); // MessageFlags.Ephemeral
                    
                    const oldKeysCount = availableKeys.length;
                    const oldSampleKeys = availableKeys.slice(0, 2);
                    
                    await forceRefreshKeys();
                    
                    const newKeysCount = availableKeys.length;
                    const newSampleKeys = availableKeys.slice(0, 2);
                    
                    await interaction.editReply({
                        content: `🔄 **Keys Manually Refreshed**\n\n**Before:**\n• Count: ${oldKeysCount}\n• Sample: \`${oldSampleKeys.join(', ')}\`\n\n**After:**\n• Count: ${newKeysCount}\n• Sample: \`${newSampleKeys.join(', ')}\`\n\n✅ Keys updated successfully!`
                    });
                } catch (error) {
                    console.error('Error manually refreshing keys:', error.message);
                    try {
                        await interaction.editReply({
                            content: '❌ **Refresh Failed**\n\nFailed to refresh keys from server.'
                        });
                    } catch (e) {
                        console.error('Failed to send refresh error reply:', e.message);
                    }
                }
                return;
            }
        } else if (interaction.isButton()) {
            // Check if interaction is already expired
            if (interaction.replied || interaction.deferred) {
                return;
            }
            
            if (interaction.customId === 'get_script') {
                try {
                    await interaction.reply({
                        content: 'RE:FACTOR Hub Script\n\n```lua\nscript_key="";\n(loadstring or load)(game:HttpGet("https://re-factor-apin-netloads-8387387b78f7djdy.onrender.com/raw/COLDBINDHub/Hub.lua?key=U2VjdXJlQXV0aEtleQ"))()\n```\n\n**Copy the code above and paste it into your executor!**',
                        flags: 64 // MessageFlags.Ephemeral
                    });
                } catch (error) {
                    console.error('Error sending script:', error.message);
                }
            } else if (interaction.customId === 'key_system') {
                try {
                    // Check for server connection and get fresh keys first (before deferring)
                    console.log('🔄 Pre-checking keys before user interaction...');
                    await ensureFreshKeys();
                    
                    // Check if interaction is still valid before deferring
                    if (interaction.replied || interaction.deferred) {
                        console.log('⚠️ Interaction already handled, skipping');
                        return;
                    }
                    
                    // Now defer the reply with timeout protection
                    await interaction.deferReply({ flags: 64 }); // MessageFlags.Ephemeral
                    
                    if (availableKeys.length === 0) {
                        await interaction.editReply({
                            content: '❌ **Key System Unavailable**\n\nServer connection issue. Please try again in a few minutes.'
                        });
                        return;
                    }
                    
                    // Check if we're using fallback keys
                    const usingFallbackKeys = availableKeys[0].includes('FALLBACK') || availableKeys[0].includes('TEMP');
                    
                    if (usingFallbackKeys) {
                        await interaction.editReply({
                            content: '❌ **Key System Temporarily Down**\n\nServer maintenance in progress. Please try again in a few minutes.'
                        });
                        return;
                    }
                    
                    // Select a random key from the available keys
                    const randomKey = availableKeys[Math.floor(Math.random() * availableKeys.length)];
                    console.log(`🎲 Distributing key: ${randomKey}`);
                    console.log(`📊 Available keys pool: ${availableKeys.length} keys`);
                    console.log(`🕒 Keys last fetched: ${new Date(lastKeyFetch).toLocaleString()}`);
                    
                    // Simple response without additional server calls to avoid timeout
                    await interaction.editReply({
                        content: `🔑 **Your RE:FACTOR Key**\n\n\`\`\`\n${randomKey}\n\`\`\`\n\n**Instructions:**\n• Copy the key above\n• Use this key in the script\n• Keys refresh every 24 hours\n\n✅ **Key is fresh and valid!**`
                    });
                    
                } catch (error) {
                    console.error('Error handling key request:', error.message);
                    
                    // More specific error handling
                    if (error.message.includes('Unknown interaction')) {
                        console.log('⚠️ Interaction expired, user needs to try again');
                        return; // Don't try to respond to expired interaction
                    }
                    
                    // Only try to respond if we haven't already and interaction is still valid
                    try {
                        if (!interaction.replied && !interaction.deferred) {
                            await interaction.reply({
                                content: '❌ **Error**\n\nPlease try again.',
                                flags: 64 // MessageFlags.Ephemeral
                            });
                        } else if (interaction.deferred && !interaction.replied) {
                            await interaction.editReply({
                                content: '❌ **Error**\n\nPlease try again.'
                            });
                        }
                    } catch (e) {
                        console.error('Failed to send error message:', e.message);
                    }
                }
            }
        }
    } catch (error) {
        console.error('Error handling interaction:', error);
        if (!interaction.replied && !interaction.deferred) {
            await interaction.reply({
                content: 'An error occurred while processing your request.',
                flags: 64 // MessageFlags.Ephemeral
            }).catch(console.error);
        }
    }
});

// Error handling to keep the bot online
process.on('uncaughtException', (error) => {
    console.error('Uncaught Exception:', error);
    // Continue running despite errors
});

process.on('unhandledRejection', (error) => {
    console.error('Unhandled Promise Rejection:', error);
    // Continue running despite promise rejections
});

let isReconnecting = false;

client.on('error', (error) => {
    console.error('Discord client error:', error);
});

client.on('shardError', (error) => {
    console.error('A websocket connection encountered an error:', error);
});

// Enhanced connection handling
client.on('disconnect', () => {
    console.log('❌ Bot disconnected from Discord');
    if (!isReconnecting) {
        console.log('🔄 Attempting to reconnect...');
        reconnectBot();
    }
});

client.on('reconnecting', () => {
    console.log('🔄 Bot is reconnecting to Discord...');
});

client.on('resume', () => {
    console.log('✅ Bot connection resumed');
    isReconnecting = false;
});

// Auto-restart function with exponential backoff
async function startBot() {
    if (isReconnecting) return;
    
    try {
        await client.login(TOKEN);
        isReconnecting = false;
        console.log('🎉 Bot successfully connected to Discord');
    } catch (err) {
        console.error('❌ Failed to connect to Discord:', err);
        reconnectBot();
    }
}

// Reconnection with exponential backoff
async function reconnectBot(attempt = 1) {
    if (isReconnecting) return;
    
    isReconnecting = true;
    const delay = Math.min(1000 * Math.pow(2, attempt), 60000); // Cap at 1 minute
    
    console.log(`🔄 Reconnection attempt ${attempt} in ${delay/1000} seconds...`);
    
    setTimeout(async () => {
        try {
            if (client.isReady()) {
                console.log('✅ Bot is already connected');
                isReconnecting = false;
                return;
            }
            
            await client.destroy();
            await client.login(TOKEN);
            isReconnecting = false;
            console.log('✅ Bot reconnected successfully');
        } catch (err) {
            console.error(`❌ Reconnection attempt ${attempt} failed:`, err);
            if (attempt < 10) {
                reconnectBot(attempt + 1);
            } else {
                console.log('❌ Max reconnection attempts reached. Restarting process...');
                process.exit(1); // This will trigger Replit to restart the process
            }
        }
    }, delay);
}

// Start the keep-alive server (for Replit)
keepAlive();

// Start the bot with auto-restart capability
startBot();