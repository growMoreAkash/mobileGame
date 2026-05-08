const express    = require('express');
const cors       = require('cors');
const morgan     = require('morgan');
const dotenv     = require('dotenv');
const connectDB  = require('./config/db');

// Load environment variables
dotenv.config();

// Connect to MongoDB
connectDB();

const app = express();

// ── Middleware ─────────────────────────────────────────────────
app.use(cors({
  origin: '*', // Allow all origins (Flutter app on emulator/device)
  methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'],
  allowedHeaders: ['Content-Type', 'Authorization'],
}));

app.use(express.json());          // Parse JSON request bodies
app.use(express.urlencoded({ extended: true }));
app.use(morgan('dev'));            // HTTP request logger

// ── Health check ───────────────────────────────────────────────
app.get('/', (req, res) => {
  res.json({
    status:  'ok',
    message: '🎮 GameZone API is running!',
    version: '1.0.0',
  });
});

// ── API Routes ─────────────────────────────────────────────────
app.use('/api/auth',    require('./routes/authRoutes'));
app.use('/api/wallet',  require('./routes/walletRoutes'));
app.use('/api/payment', require('./routes/paymentRoutes'));
app.use('/api/users',   require('./routes/userRoutes'));
app.use('/api/learning', require('./routes/learningRoutes'));
app.use('/api/admin',   require('./routes/adminRoutes'));
app.use('/api/admin/modules', require('./routes/learningModuleRoutes'));
app.use('/api/admin/submodules', require('./routes/subModuleRoutes'));
app.use('/api/game',    require('./routes/gameRoutes'));
app.use('/api/multiplayer', require('./routes/multiplayerRoutes'));
app.use('/api/tournament',  require('./routes/tournamentRoutes'));

// ── 404 handler ────────────────────────────────────────────────
app.use((req, res) => {
  res.status(404).json({ message: `Route ${req.originalUrl} not found` });
});

// ── Global error handler ───────────────────────────────────────
app.use((err, req, res, next) => {
  console.error('Server Error:', err.stack);
  res.status(err.status || 500).json({
    message: err.message || 'Internal Server Error',
  });
});

// ── Start server ───────────────────────────────────────────────
const PORT = process.env.PORT || 5000;
app.listen(PORT, () => {
  console.log(`\n🚀 GameZone Server running on http://localhost:${PORT}`);
  console.log(`📡 API Base: http://localhost:${PORT}/api\n`);
});
