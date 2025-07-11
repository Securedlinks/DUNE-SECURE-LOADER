# RE:FACTOR Hub - Automatic Key Rotation System

## Overview
The RE:FACTOR Hub now features an advanced automatic key rotation system that refreshes all authentication keys every 24 hours for enhanced security.

## How It Works

### Server-Side (server.js)
- **Automatic Key Generation**: New keys are generated every 24 hours
- **Instant Invalidation**: Old keys become invalid immediately when rotation occurs
- **Dynamic Key Pool**: 15 unique keys generated each rotation
- **Secure API**: Bot authentication required to fetch keys

### Bot-Side (Discordbot/bot.js)
- **Auto-Refresh**: Bot automatically fetches fresh keys from your server
- **Real-Time Updates**: Keys are refreshed every hour to stay current
- **Fallback System**: Uses backup keys if server is unreachable
- **User Notifications**: Users are informed about key expiration times

## New Features

### Discord Commands
- `/secure` - Main hub panel (updated with rotation info)
- `/keystatus` - Check key system status and rotation schedule
- `/dig`, `/grow`, `/aimbot` - Game-specific information

### API Endpoints
- `GET /api/bot/keys` - Bot authentication endpoint for fresh keys
- `GET /api/key-status` - Public key rotation status
- `POST /api/admin/rotate-keys` - Manual key rotation (admin only)

## Setup Instructions

### 1. Update Your Server
Your server.js has been updated with the new key rotation system. The changes include:
- Dynamic key generation every 24 hours
- New API endpoints for bot communication
- Enhanced logging and monitoring

### 2. Update Your Bot
1. Navigate to the `Discordbot` folder
2. Run `install-dependencies.bat` to install required packages
3. Set the `SERVER_URL` environment variable to your server URL
4. Start the bot with `npm start`

### 3. Environment Variables
Make sure to set these in your hosting platform:
```
TOKEN=your_discord_bot_token
SERVER_URL=https://your-server-domain.com
```

## Security Features

### Key Rotation
- Keys automatically expire after 24 hours
- New keys are generated with random components
- Old keys are immediately invalidated
- No overlap between old and new key sets

### Bot Authentication
- Bot uses secure token to fetch keys from server
- Rate limiting prevents abuse
- Fallback system ensures uptime

### User Experience
- Users get real-time rotation information
- Clear expiration warnings
- Easy key refresh through Discord

## Monitoring

### Server Logs
- Key rotation events are logged with timestamps
- Bot API requests are tracked
- Key validation attempts are monitored

### Bot Logs
- Key fetch operations are logged
- Rotation schedule is displayed
- Error handling with fallback keys

## Troubleshooting

### Bot Not Getting Keys
1. Check if `SERVER_URL` is set correctly
2. Verify bot token authentication
3. Check server logs for API requests
4. Ensure server is accessible from bot hosting

### Keys Not Working
1. Check if 24 hours have passed (keys expired)
2. Use `/keystatus` to check rotation schedule
3. Get a new key using `/secure` command
4. Verify server key rotation is working

### Manual Key Rotation
Admins can manually rotate keys through the web dashboard:
1. Login to admin panel
2. Go to API section
3. Use "Rotate Keys" endpoint
4. Bot will fetch new keys automatically

## Benefits

1. **Enhanced Security**: Keys expire automatically
2. **Zero Downtime**: Seamless key rotation
3. **User Friendly**: Clear expiration notifications
4. **Scalable**: Easy to modify rotation intervals
5. **Monitored**: Full logging and status tracking

## Future Enhancements

- Multiple rotation intervals for different access levels
- Key usage analytics
- Geographic key distribution
- Advanced authentication methods

---

*This system ensures your RE:FACTOR Hub remains secure while providing users with a smooth experience.*
