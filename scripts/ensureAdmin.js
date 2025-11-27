const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const User = require('../models/User');
const dotenv = require('dotenv');

// Load environment variables
dotenv.config();

async function ensureAdmin() {
  try {
    // Connect to MongoDB
    await mongoose.connect(process.env.MONGODB_URI || 'mongodb://localhost:27017/ar-campus-navigator', {
      useNewUrlParser: true,
      useUnifiedTopology: true,
    });

    const adminEmail = 'thakurnikee47@gmail.com';
    const adminPassword = 'dipendra981981';

    // Check if admin already exists
    let admin = await User.findOne({ email: adminEmail });

    if (admin) {
      // Update existing admin
      admin.password = await bcrypt.hash(adminPassword, 10);
      admin.role = 'admin';
      admin.isActive = true;
      await admin.save();
      console.log('Admin credentials updated successfully');
    } else {
      // Create new admin
      admin = new User({
        name: 'Admin',
        email: adminEmail,
        password: adminPassword, // Will be hashed by pre-save hook
        role: 'admin',
        isActive: true,
        contact: '1234567890',
        age: 30
      });

      await admin.save();
      console.log('Admin user created successfully');
    }

    console.log('Admin email:', adminEmail);
    console.log('Admin password:', adminPassword);
    process.exit(0);
  } catch (error) {
    console.error('Error ensuring admin user:', error);
    process.exit(1);
  }
}

ensureAdmin();
