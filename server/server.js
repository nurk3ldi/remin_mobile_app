const express = require('express');
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const cors = require('cors');
const { body, validationResult } = require('express-validator');
require('dotenv').config();

const nodemailer = require('nodemailer');
const crypto = require('crypto');

const app = express();
const PORT = process.env.PORT || 3000;
const JWT_SECRET = process.env.JWT_SECRET || 'remin_secret_key_2024';

app.use(cors());
app.use(express.json());

const MONGODB_URI = process.env.MONGODB_URI || 'mongodb://localhost:27017/remin';

mongoose.connect(MONGODB_URI, {
  useNewUrlParser: true,
  useUnifiedTopology: true,
  serverSelectionTimeoutMS: 5000,
  socketTimeoutMS: 45000,
})
.then(() => console.log('MongoDB қосылды'))
.catch(err => console.error('MongoDB қосылу қатесі:', err));

const UserSchema = new mongoose.Schema({
  name: { type: String, required: true },
  email: { type: String, required: true, unique: true },
  password: { type: String, required: true },
  profileImage: { type: String, default: '' },
  createdAt: { type: Date, default: Date.now }
});

const ReminderSchema = new mongoose.Schema({
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  title: { type: String, required: true },
  description: { type: String },
  date: { type: Date, required: true },
  time: { type: String },
  completed: { type: Boolean, default: false },
  createdAt: { type: Date, default: Date.now }
});

const TodoSchema = new mongoose.Schema({
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  task: { type: String, required: true },
  completed: { type: Boolean, default: false },
  createdAt: { type: Date, default: Date.now }
});

const NoteSchema = new mongoose.Schema({
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  title: { type: String, required: true },
  content: { type: String, required: true },
  createdAt: { type: Date, default: Date.now },
  updatedAt: { type: Date, default: Date.now }
});

const User = mongoose.model('User', UserSchema);
const Reminder = mongoose.model('Reminder', ReminderSchema);
const Todo = mongoose.model('Todo', TodoSchema);
const Note = mongoose.model('Note', NoteSchema);

const authMiddleware = async (req, res, next) => {
  try {
    const token = req.header('Authorization')?.replace('Bearer ', '');
    
    if (!token) {
      return res.status(401).json({ error: 'Токен жоқ' });
    }
    
    const decoded = jwt.verify(token, JWT_SECRET);
    const user = await User.findById(decoded.userId);
    
    if (!user) {
      return res.status(401).json({ error: 'Пайдаланушы табылмады' });
    }
    
    req.user = user;
    req.token = token;
    next();
  } catch (error) {
    res.status(401).json({ error: 'Токен жарамсыз' });
  }
};

const transporter = nodemailer.createTransport({
  host: 'smtp.mail.ru',
  port: 465,
  secure: true,
  auth: {
    user: process.env.MAILRU_USER,
    pass: process.env.MAILRU_PASS
  }
});

const PasswordResetTokenSchema = new mongoose.Schema({
  userId: { 
    type: mongoose.Schema.Types.ObjectId, 
    ref: 'User', 
    required: true 
  },
  token: { 
    type: String, 
    required: true 
  },
  expiresAt: { 
    type: Date, 
    required: true,
    default: () => new Date(Date.now() + 3600000) // 1 сағат
  },
  used: { 
    type: Boolean, 
    default: false 
  },
  createdAt: { 
    type: Date, 
    default: Date.now 
  }
});

const PasswordResetToken = mongoose.model('PasswordResetToken', PasswordResetTokenSchema);

app.post('/api/forgot-password', [
  body('email').isEmail().withMessage('Жарамды email енгізіңіз')
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({ errors: errors.array() });
  }
  
  try {
    const { email } = req.body;
    
    const user = await User.findOne({ email });
    if (!user) {

      return res.json({ 
        message: 'Егер бұл email тіркелген болса, қалпына келтіру коды жіберілді' 
      });
    }
    

    await PasswordResetToken.deleteMany({ 
      userId: user._id,
      used: false 
    });
    
    const resetCode = Math.floor(100000 + Math.random() * 900000).toString();
    
    const resetToken = new PasswordResetToken({
      userId: user._id,
      token: resetCode
    });
    
    await resetToken.save();
    
    const mailOptions = {
      from: process.env.MAILRU_USER,
      to: email,
      subject: 'Reminder - Құпиясөзді қалпына келтіру',
      html: `
        <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
          <h2 style="color: #6C63FF;">Құпиясөзді қалпына келтіру</h2>
          <p>Саламатсыз ба, ${user.name}!</p>
          <p>Сіз құпиясөзді қалпына келтіруді сұрадыңыз. Төмендегі 6 таңбалы кодты пайдаланыңыз:</p>
          <div style="background-color: #f8f9ff; padding: 20px; text-align: center; margin: 20px 0; border-radius: 10px;">
            <h1 style="color: #6C63FF; font-size: 36px; letter-spacing: 10px;">${resetCode}</h1>
          </div>
          <p>Бұл код 1 сағатқа жарамды. Егер сіз бұл сұрауды жібермеген болсаңыз, осы хабарды елемеңіз.</p>
          <p style="color: #666; font-size: 14px; margin-top: 30px;">
            Құрметпен,<br>
            Reminder командасы
          </p>
        </div>
      `
    };
    
    try {
      await transporter.sendMail(mailOptions);
      console.log(`Қалпына келтіру коды ${email} почтасына жіберілді`);
    } catch (mailError) {
      console.error('Email жіберу қатесі:', mailError);
      return res.status(500).json({ error: 'Email жіберу қатесі' });
    }
    
    res.json({ 
      message: 'Егер бұл email тіркелген болса, қалпына келтіру коды жіберілді',
      expiresIn: 3600 
    });
    
  } catch (error) {
    console.error('Құпиясөзді қалпына келтіру қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.post('/api/verify-reset-code', [
  body('email').isEmail().withMessage('Жарамды email енгізіңіз'),
  body('code').isLength({ min: 6, max: 6 }).withMessage('Код 6 таңба болуы керек')
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({ errors: errors.array() });
  }
  
  try {
    const { email, code } = req.body;
    
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(404).json({ error: 'Пайдаланушы табылмады' });
    }
    
    const resetToken = await PasswordResetToken.findOne({
      userId: user._id,
      token: code,
      used: false,
      expiresAt: { $gt: new Date() }
    });
    
    if (!resetToken) {
      return res.status(400).json({ error: 'Жарамсыз немесе мерзімі өткен код' });
    }
    
    const verificationToken = jwt.sign(
      { 
        userId: user._id, 
        resetTokenId: resetToken._id 
      }, 
      JWT_SECRET, 
      { expiresIn: '15m' }
    );
    
    res.json({
      message: 'Код расталды',
      verificationToken
    });
    
  } catch (error) {
    console.error('Код тексеру қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.post('/api/reset-password', [
  body('verificationToken').notEmpty().withMessage('Токен қажет'),
  body('newPassword').isLength({ min: 6 }).withMessage('Құпиясөз кемінде 6 таңба болуы керек')
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({ errors: errors.array() });
  }
  
  try {
    const { verificationToken, newPassword } = req.body;
    
    let decoded;
    try {
      decoded = jwt.verify(verificationToken, JWT_SECRET);
    } catch (error) {
      return res.status(401).json({ error: 'Жарамсыз немесе мерзімі өткен токен' });
    }
    
    const { userId, resetTokenId } = decoded;
    
    const resetToken = await PasswordResetToken.findOne({
      _id: resetTokenId,
      userId: userId,
      used: false
    });
    
    if (!resetToken) {
      return res.status(400).json({ error: 'Жарамсыз токен' });
    }
    
    const user = await User.findById(userId);
    if (!user) {
      return res.status(404).json({ error: 'Пайдаланушы табылмады' });
    }

    const hashedPassword = await bcrypt.hash(newPassword, 10);
    

    user.password = hashedPassword;
    await user.save();
    

    resetToken.used = true;
    await resetToken.save();
    

    await PasswordResetToken.deleteMany({ 
      userId: userId,
      used: false 
    });
    
    res.json({
      message: 'Құпиясөз сәтті өзгертілді',
      success: true
    });
    
  } catch (error) {
    console.error('Құпиясөзді қалпына келтіру қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});


app.post('/api/register', [
  body('name').notEmpty().withMessage('Атыңызды енгізіңіз'),
  body('email').isEmail().withMessage('Жарамды email енгізіңіз'),
  body('password').isLength({ min: 6 }).withMessage('Құпия сөз кемінде 6 таңбадан тұруы керек')
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({ errors: errors.array() });
  }
  
  try {
    const { name, email, password } = req.body;
    
    const existingUser = await User.findOne({ email });
    if (existingUser) {
      return res.status(400).json({ error: 'Бұл email бойынша тіркелген пайдаланушы бар' });
    }
    
    const hashedPassword = await bcrypt.hash(password, 10);
    
    const user = new User({
      name,
      email,
      password: hashedPassword
    });
    
    await user.save();
    
    const token = jwt.sign({ userId: user._id }, JWT_SECRET, { expiresIn: '7d' });
    
    res.status(201).json({
      message: 'Тіркелу сәтті аяқталды',
      user: {
        id: user._id,
        name: user.name,
        email: user.email
      },
      token
    });
  } catch (error) {
    console.error('Тіркелу қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.post('/api/login', [
  body('email').isEmail().withMessage('Жарамды email енгізіңіз'),
  body('password').notEmpty().withMessage('Құпия сөзді енгізіңіз')
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({ errors: errors.array() });
  }
  
  try {
    const { email, password } = req.body;

    const user = await User.findOne({ email });
    if (!user) {
      return res.status(401).json({ error: 'Қате email немесе құпия сөз' });
    }
    
    const isPasswordValid = await bcrypt.compare(password, user.password);
    if (!isPasswordValid) {
      return res.status(401).json({ error: 'Қате email немесе құпия сөз' });
    }
    
    const token = jwt.sign({ userId: user._id }, JWT_SECRET, { expiresIn: '7d' });
    
    res.json({
      message: 'Кіру сәтті аяқталды',
      user: {
        id: user._id,
        name: user.name,
        email: user.email,
        profileImage: user.profileImage
      },
      token
    });
  } catch (error) {
    console.error('Кіру қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.get('/api/user', authMiddleware, async (req, res) => {
  try {
    res.json({
      user: {
        id: req.user._id,
        name: req.user.name,
        email: req.user.email,
        profileImage: req.user.profileImage,
        createdAt: req.user.createdAt
      }
    });
  } catch (error) {
    console.error('Пайдаланушы ақпаратын алу қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.put('/api/user', authMiddleware, async (req, res) => {
  try {
    const { name, profileImage } = req.body;
    
    const updateData = {};
    if (name) updateData.name = name;
    if (profileImage !== undefined) updateData.profileImage = profileImage;
    
    const user = await User.findByIdAndUpdate(
      req.user._id,
      updateData,
      { new: true }
    );
    
    res.json({
      message: 'Пайдаланушы ақпараты жаңартылды',
      user: {
        id: user._id,
        name: user.name,
        email: user.email,
        profileImage: user.profileImage
      }
    });
  } catch (error) {
    console.error('Пайдаланушыны жаңарту қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});


app.post('/api/reminders', authMiddleware, [
  body('title').notEmpty().withMessage('Тақырыпты енгізіңіз'),
  body('date').notEmpty().withMessage('Күнді енгізіңіз')
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({ errors: errors.array() });
  }
  
  try {
    const { title, description, date, time } = req.body;
    
    const reminder = new Reminder({
      userId: req.user._id,
      title,
      description,
      date: new Date(date),
      time,
      completed: false
    });
    
    await reminder.save();
    
    res.status(201).json({
      message: 'Еске салу қосылды',
      reminder
    });
  } catch (error) {
    console.error('Еске салу қосу қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.get('/api/reminders', authMiddleware, async (req, res) => {
  try {
    const { date } = req.query;
    let query = { userId: req.user._id };
    
    if (date) {
      const startDate = new Date(date);
      startDate.setHours(0, 0, 0, 0);
      
      const endDate = new Date(date);
      endDate.setHours(23, 59, 59, 999);
      
      query.date = { $gte: startDate, $lte: endDate };
    }
    
    const reminders = await Reminder.find(query).sort({ date: 1, time: 1 });
    
    res.json({ reminders });
  } catch (error) {
    console.error('Еске салуларды алу қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.put('/api/reminders/:id', authMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    const { title, description, date, time, completed } = req.body;
    
    const reminder = await Reminder.findOneAndUpdate(
      { _id: id, userId: req.user._id },
      { title, description, date: date ? new Date(date) : undefined, time, completed },
      { new: true }
    );
    
    if (!reminder) {
      return res.status(404).json({ error: 'Еске салу табылмады' });
    }
    
    res.json({
      message: 'Еске салу жаңартылды',
      reminder
    });
  } catch (error) {
    console.error('Еске салуды жаңарту қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.delete('/api/reminders/:id', authMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    
    const reminder = await Reminder.findOneAndDelete({ _id: id, userId: req.user._id });
    
    if (!reminder) {
      return res.status(404).json({ error: 'Еске салу табылмады' });
    }
    
    res.json({ message: 'Еске салу жойылды' });
  } catch (error) {
    console.error('Еске салуды жою қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.post('/api/todos', authMiddleware, [
  body('task').notEmpty().withMessage('Тапсырманы енгізіңіз')
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({ errors: errors.array() });
  }
  
  try {
    const { task } = req.body;
    
    const todo = new Todo({
      userId: req.user._id,
      task,
      completed: false
    });
    
    await todo.save();
    
    res.status(201).json({
      message: 'Тапсырма қосылды',
      todo
    });
  } catch (error) {
    console.error('Todo қосу қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.get('/api/todos', authMiddleware, async (req, res) => {
  try {
    const todos = await Todo.find({ userId: req.user._id }).sort({ createdAt: -1 });
    
    res.json({ todos });
  } catch (error) {
    console.error('Todo-ларды алу қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.put('/api/todos/:id', authMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    const { task, completed } = req.body;
    
    const todo = await Todo.findOneAndUpdate(
      { _id: id, userId: req.user._id },
      { task, completed },
      { new: true }
    );
    
    if (!todo) {
      return res.status(404).json({ error: 'Тапсырма табылмады' });
    }
    
    res.json({
      message: 'Тапсырма жаңартылды',
      todo
    });
  } catch (error) {
    console.error('Todo жаңарту қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.delete('/api/todos/:id', authMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    
    const todo = await Todo.findOneAndDelete({ _id: id, userId: req.user._id });
    
    if (!todo) {
      return res.status(404).json({ error: 'Тапсырма табылмады' });
    }
    
    res.json({ message: 'Тапсырма жойылды' });
  } catch (error) {
    console.error('Todo жою қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.post('/api/notes', authMiddleware, [
  body('title').notEmpty().withMessage('Тақырыпты енгізіңіз'),
  body('content').notEmpty().withMessage('Мазмұнды енгізіңіз')
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({ errors: errors.array() });
  }
  
  try {
    const { title, content } = req.body;
    
    const note = new Note({
      userId: req.user._id,
      title,
      content,
      updatedAt: new Date()
    });
    
    await note.save();
    
    res.status(201).json({
      message: 'Заметка қосылды',
      note
    });
  } catch (error) {
    console.error('Заметка қосу қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.get('/api/notes', authMiddleware, async (req, res) => {
  try {
    const notes = await Note.find({ userId: req.user._id }).sort({ updatedAt: -1 });
    
    res.json({ notes });
  } catch (error) {
    console.error('Заметкаларды алу қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.put('/api/notes/:id', authMiddleware, [
  body('title').notEmpty().withMessage('Тақырыпты енгізіңіз'),
  body('content').notEmpty().withMessage('Мазмұнды енгізіңіз')
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(400).json({ errors: errors.array() });
  }
  
  try {
    const { id } = req.params;
    const { title, content } = req.body;
    
    const note = await Note.findOneAndUpdate(
      { _id: id, userId: req.user._id },
      { title, content, updatedAt: new Date() },
      { new: true }
    );
    
    if (!note) {
      return res.status(404).json({ error: 'Заметка табылмады' });
    }
    
    res.json({
      message: 'Заметка жаңартылды',
      note
    });
  } catch (error) {
    console.error('Заметканы жаңарту қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.delete('/api/notes/:id', authMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    
    const note = await Note.findOneAndDelete({ _id: id, userId: req.user._id });
    
    if (!note) {
      return res.status(404).json({ error: 'Заметка табылмады' });
    }
    
    res.json({ message: 'Заметка жойылды' });
  } catch (error) {
    console.error('Заметканы жою қатесі:', error);
    res.status(500).json({ error: 'Сервер қатесі' });
  }
});

app.get('/api/health', (req, res) => {
  res.json({ 
    status: 'Сервер жұмыс істеуде', 
    timestamp: new Date().toISOString() 
  });
});

app.listen(PORT, () => {
  console.log(`Сервер ${PORT} портында жұмыс істеуде`);
});