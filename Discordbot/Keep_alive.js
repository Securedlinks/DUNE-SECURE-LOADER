const express = require('express');
const server = express();

// Add middleware to log requests
server.use((req, res, next) => {
  console.log(`${new Date().toISOString()} - ${req.method} ${req.url} - ${req.headers['user-agent'] || 'No User-Agent'}`);
  next();
});

// Set proper headers for monitoring services
server.use((req, res, next) => {
  res.header('Content-Type', 'application/json');
  res.header('Cache-Control', 'no-cache');
  next();
});

// Health check endpoint - this is what UptimeRobot should ping
server.get('/health', (req, res) => {
  res.status(200).json({
    status: 'OK',
    timestamp: new Date().toISOString(),
    uptime: process.uptime()
  });
});

// Root endpoint with bot status
server.get('/', (req, res) => {
  res.status(200).json({
    message: 'RE:FACTOR Bot is running!',
    status: 'online',
    timestamp: new Date().toISOString(),
    uptime: process.uptime()
  });
});

// Ping endpoint for UptimeRobot
server.get('/ping', (req, res) => {
  res.status(200).send('pong');
});

// Status endpoint
server.get('/status', (req, res) => {
  res.status(200).json({
    bot: 'RE:FACTOR Discord Bot',
    status: 'operational',
    uptime: process.uptime(),
    memory: process.memoryUsage(),
    timestamp: new Date().toISOString()
  });
});

// Catch-all route for any other requests
server.all('*', (req, res) => {
  res.status(200).json({
    message: 'RE:FACTOR Bot is running!',
    timestamp: new Date().toISOString()
  });
});

function keepAlive() {
  const port = process.env.PORT || 3000;
  server.listen(port, '0.0.0.0', () => {
    console.log(`🌐 Server is ready on port ${port}`);
    console.log(`📊 For UptimeRobot, use your app URL + /health`);
    console.log(`🔍 Status endpoint: your-app-url/status`);
    
    // Heartbeat to keep the process alive
    setInterval(() => {
      console.log(`💓 Heartbeat - ${new Date().toISOString()} - Uptime: ${Math.floor(process.uptime())}s`);
    }, 300000); // Every 5 minutes
  });
}

module.exports = keepAlive;