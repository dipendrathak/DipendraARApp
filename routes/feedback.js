const express = require('express');
const router = express.Router();
const { check, validationResult } = require('express-validator');
const { protect } = require('../middleware/auth');
const Feedback = require('../models/Feedback');

// @desc    Submit feedback
// @route   POST /api/feedback
// @access  Private
router.post('/', [
    protect,
    [
        check('message', 'Please include your feedback message').not().isEmpty(),
        check('rating', 'Please provide a rating between 1 and 5').isInt({ min: 1, max: 5 })
    ]
], async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
        return res.status(400).json({ errors: errors.array() });
    }

    try {
        const { message, rating, metadata } = req.body;

        const feedback = new Feedback({
            user: req.user.id,
            message,
            rating,
            metadata: metadata || {}
        });

        const savedFeedback = await feedback.save();
        
        // Populate user details
        await savedFeedback.populate('user', 'name email');
        
        res.status(201).json(savedFeedback);
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

// @desc    Get user's feedback history
// @route   GET /api/feedback/my-feedback
// @access  Private
router.get('/my-feedback', protect, async (req, res) => {
    try {
        const feedbacks = await Feedback.find({ user: req.user.id })
            .sort({ createdAt: -1 });
        res.json(feedbacks);
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

// @desc    Get feedback by ID
// @route   GET /api/feedback/:id
// @access  Private
router.get('/:id', protect, async (req, res) => {
    try {
        const feedback = await Feedback.findById(req.params.id)
            .populate('user', 'name email')
            .populate('response.respondedBy', 'name');
            
        if (!feedback) {
            return res.status(404).json({ message: 'Feedback not found' });
        }

        // Check if the user is the owner or an admin
        if (feedback.user._id.toString() !== req.user.id && req.user.role !== 'admin') {
            return res.status(403).json({ message: 'Not authorized to view this feedback' });
        }

        res.json(feedback);
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

// @desc    Update feedback (user can only update their own feedback)
// @route   PUT /api/feedback/:id
// @access  Private
router.put('/:id', [
    protect,
    [
        check('message', 'Please include your feedback message').not().isEmpty(),
        check('rating', 'Please provide a rating between 1 and 5').isInt({ min: 1, max: 5 })
    ]
], async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
        return res.status(400).json({ errors: errors.array() });
    }

    try {
        const { message, rating } = req.body;
        
        let feedback = await Feedback.findById(req.params.id);
        
        if (!feedback) {
            return res.status(404).json({ message: 'Feedback not found' });
        }

        // Check if the user is the owner
        if (feedback.user.toString() !== req.user.id) {
            return res.status(403).json({ message: 'Not authorized to update this feedback' });
        }

        // Only allow updates to pending feedback
        if (feedback.status !== 'pending') {
            return res.status(400).json({ message: 'Only pending feedback can be updated' });
        }

        feedback.message = message || feedback.message;
        feedback.rating = rating || feedback.rating;
        feedback.updatedAt = Date.now();

        const updatedFeedback = await feedback.save();
        
        res.json(updatedFeedback);
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

// @desc    Delete feedback (user can only delete their own feedback)
// @route   DELETE /api/feedback/:id
// @access  Private
router.delete('/:id', protect, async (req, res) => {
    try {
        const feedback = await Feedback.findById(req.params.id);
        
        if (!feedback) {
            return res.status(404).json({ message: 'Feedback not found' });
        }

        // Check if the user is the owner or an admin
        if (feedback.user.toString() !== req.user.id && req.user.role !== 'admin') {
            return res.status(403).json({ message: 'Not authorized to delete this feedback' });
        }

        await feedback.remove();
        
        res.json({ message: 'Feedback removed' });
    } catch (error) {
        console.error(error);
        res.status(500).json({ message: 'Server error' });
    }
});

module.exports = router;
