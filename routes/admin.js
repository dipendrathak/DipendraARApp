const express = require('express');
const router = express.Router();
const { check } = require('express-validator');
const { protect, admin } = require('../middleware/auth');
const User = require('../models/User');
const Feedback = require('../models/Feedback');

// @desc    Get all users (admin only)
// @route   GET /api/admin/users
// @access  Private/Admin
router.get('/users', protect, admin, async (req, res) => {
    try {
        const users = await User.find({}).select('-password');
        res.json(users);
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

// @desc    Get user by ID (admin only)
// @route   GET /api/admin/users/:id
// @access  Private/Admin
router.get('/users/:id', protect, admin, async (req, res) => {
    try {
        const user = await User.findById(req.params.id).select('-password');
        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }
        res.json(user);
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

// @desc    Update user (admin only)
// @route   PUT /api/admin/users/:id
// @access  Private/Admin
router.put('/users/:id', [
    protect,
    admin,
    [
        check('name', 'Name is required').not().isEmpty(),
        check('email', 'Please include a valid email').isEmail(),
        check('role', 'Role is required').isIn(['user', 'admin'])
    ]
], async (req, res) => {
    try {
        const { name, email, role, contact, age, isActive } = req.body;
        
        const user = await User.findById(req.params.id);
        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }

        // Check if email is already taken by another user
        if (email && email !== user.email) {
            const emailExists = await User.findOne({ email });
            if (emailExists) {
                return res.status(400).json({ message: 'Email already in use' });
            }
        }

        // Update user fields
        user.name = name || user.name;
        user.email = email || user.email;
        user.role = role || user.role;
        if (contact !== undefined) user.contact = contact;
        if (age !== undefined) user.age = age;
        if (isActive !== undefined) user.isActive = isActive;

        const updatedUser = await user.save();
        
        res.json({
            _id: updatedUser._id,
            name: updatedUser.name,
            email: updatedUser.email,
            role: updatedUser.role,
            contact: updatedUser.contact,
            age: updatedUser.age,
            isActive: updatedUser.isActive
        });
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

// @desc    Delete user (admin only)
// @route   DELETE /api/admin/users/:id
// @access  Private/Admin
router.delete('/users/:id', protect, admin, async (req, res) => {
    try {
        // Prevent deleting own account
        if (req.user.id === req.params.id) {
            return res.status(400).json({ message: 'Cannot delete your own account' });
        }

        const user = await User.findByIdAndDelete(req.params.id);
        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }

        // Delete all feedback from this user
        await Feedback.deleteMany({ user: req.params.id });

        res.json({ message: 'User and associated data removed' });
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

// @desc    Get all feedback (admin only)
// @route   GET /api/admin/feedback
// @access  Private/Admin
router.get('/feedback', protect, admin, async (req, res) => {
    try {
        const feedbacks = await Feedback.find({})
            .populate('user', 'name email')
            .sort({ createdAt: -1 });
        res.json(feedbacks);
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

// @desc    Update feedback status (admin only)
// @route   PUT /api/admin/feedback/:id
// @access  Private/Admin
router.put('/feedback/:id', [
    protect,
    admin,
    [
        check('status', 'Status is required').isIn(['pending', 'reviewed', 'resolved', 'spam']),
        check('response.message', 'Response message is required').if((value, { req }) => 
            req.body.status === 'resolved' || req.body.status === 'reviewed'
        ).notEmpty()
    ]
], async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
        return res.status(400).json({ errors: errors.array() });
    }

    try {
        const { status, response } = req.body;
        
        const feedback = await Feedback.findById(req.params.id);
        if (!feedback) {
            return res.status(404).json({ message: 'Feedback not found' });
        }

        feedback.status = status;
        
        if (response && response.message) {
            feedback.response = {
                message: response.message,
                respondedBy: req.user.id,
                respondedAt: Date.now()
            };
        }

        const updatedFeedback = await feedback.save();
        
        res.json(updatedFeedback);
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

// @desc    Get app statistics (admin only)
// @route   GET /api/admin/stats
// @access  Private/Admin
router.get('/stats', protect, admin, async (req, res) => {
    try {
        const [
            totalUsers,
            activeUsers,
            totalFeedback,
            feedbackByStatus
        ] = await Promise.all([
            User.countDocuments(),
            User.countDocuments({ isActive: true }),
            Feedback.countDocuments(),
            Feedback.aggregate([
                { $group: { _id: '$status', count: { $sum: 1 } } }
            ])
        ]);

        // Format feedback stats
        const feedbackStats = {};
        feedbackByStatus.forEach(stat => {
            feedbackStats[stat._id] = stat.count;
        });

        res.json({
            users: {
                total: totalUsers,
                active: activeUsers
            },
            feedback: {
                total: totalFeedback,
                ...feedbackStats
            }
        });
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

module.exports = router;
