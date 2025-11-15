import express from 'express';
import cors from 'cors';
import bodyParser from 'body-parser';
import { pool } from './db.js'; // Connexion PostgreSQL
import bcrypt from 'bcrypt';
import 'dotenv/config';
import nodemailer from 'nodemailer';
const app = express();
const PORT = 3000;

app.use(cors());
app.use(bodyParser.json());

// ✅ Vérifier la connexion à PostgreSQL
pool.connect()
  .then(() => console.log('✅ Connecté à PostgreSQL (mode JSONB)'))
  .catch(err => console.error('❌ Erreur de connexion PostgreSQL:', err));

// --- USERS (signup avec validation email) ---

app.post('/api/signup', async (req, res) => {
  const { username, email, password } = req.body;

  // ✅ 1. Vérifier que tous les champs sont présents
  if (!username || !email || !password) {
    return res.status(400).json({ message: 'Tous les champs sont requis.' });
  }

  // ✅ 2. Valider le format de l'email (doit contenir @ et .)
  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  if (!emailRegex.test(email)) {
    return res.status(400).json({ message: 'Adresse email invalide.' });
  }

  try {
    // 🔍 3. Vérifier si l'email existe déjà
    const existing = await pool.query(
      'SELECT id FROM users WHERE data->>\'email\' = $1',
      [email]
    );

    if (existing.rows.length > 0) {
      return res.status(409).json({ message: 'Email déjà enregistré.' });
    }

    // ➕ 4. Créer l'utilisateur (rôle par défaut = 'user')
    const result = await pool.query(
      'INSERT INTO users (data) VALUES ($1) RETURNING id',
      [{
        username,
        email,
        password: await bcrypt.hash(password, 10),
        role: 'user'
      }]
    );

    res.status(201).json({
      message: 'Utilisateur enregistré avec succès !',
      id: result.rows[0].id
    });
  } catch (err) {
    console.error('Erreur inscription:', err);
    res.status(500).json({ message: 'Erreur serveur lors de l\'inscription.' });
  }
});

// 🔐 POST /api/login
app.post('/api/login', async (req, res) => {
  const { username, password } = req.body;

  if (!username || !password) {
    return res.status(400).json({ message: 'Username et mot de passe requis.' });
  }

  try {
    // 🔍 Rechercher un utilisateur avec ce username
    const result = await pool.query(
      'SELECT id, data FROM users WHERE data->>\'username\' = $1',
      [username]
    );

    if (result.rows.length === 0) {
      return res.status(401).json({ message: 'Identifiants invalides.' });
    }

    const user = result.rows[0];
    const storedPassword = user.data.password;

    if (!await bcrypt.compare(password, storedPassword)) {
      return res.status(401).json({ message: 'Identifiants invalides.' });
    }

    // ✅ Succès : retourner les infos utilisateur (sans le mot de passe)
    const { password: _, ...safeData } = user.data;
    res.json({
      id: user.id,
      ...safeData
    });
  } catch (err) {
    console.error('Erreur login:', err);
    res.status(500).json({ message: 'Erreur serveur.' });
  }
});

// 📧 POST /api/forgot-password
app.post('/api/forgot-password', async (req, res) => {
  const { email } = req.body;

  if (!email) {
    return res.status(400).json({ message: 'Email requis.' });
  }

  try {
    const result = await pool.query(
      'SELECT id FROM users WHERE data->>\'email\' = $1',
      [email]
    );

    if (result.rows.length === 0) {
      return res.status(200).json({
        message: 'Si cet email est associé à un compte, un code vous a été envoyé.'
      });
    }

    // 🔢 Génère un code à 6 chiffres
    const resetCode = Math.floor(100000 + Math.random() * 900000).toString();

    // ⏳ Sauvegarde temporairement (en mémoire pour l'instant)
    if (!global.resetCodes) global.resetCodes = {};
    global.resetCodes[email] = { code: resetCode, userId: result.rows[0].id, expiresAt: Date.now() + 10 * 60 * 1000 }; // 10 min

    // 📧 Envoie le code par email
    const transporter = nodemailer.createTransport({
      service: 'gmail',
      auth: { user: process.env.EMAIL_USER, pass: process.env.EMAIL_PASS },
    });

    await transporter.sendMail({
      from: process.env.EMAIL_USER,
      to: email,
      subject: 'Votre code de réinitialisation - Booking Hotel',
      text: `Votre code de réinitialisation est : ${resetCode}\nValable 10 minutes.`,
      html: `<h2>Votre code de réinitialisation</h2><p><strong>${resetCode}</strong></p><p>Valable 10 minutes.</p>`,
    });

    res.status(200).json({
      message: 'Si cet email est associé à un compte, un code vous a été envoyé.'
    });
  } catch (err) {
    console.error('Erreur forgot-password:', err);
    res.status(500).json({ message: 'Erreur serveur.' });
  }
});

app.post('/api/reset-password', async (req, res) => {
  const { email, code, newPassword } = req.body;

  if (!email || !code || !newPassword) {
    return res.status(400).json({ message: 'Données manquantes.' });
  }

  try {
    // 🔍 Vérifie le code (simulé)
    if (!global.resetCodes || !global.resetCodes[email]) {
      return res.status(400).json({ message: 'Code invalide ou expiré.' });
    }

    const { code: storedCode, userId } = global.resetCodes[email];
    if (storedCode !== code) {
      return res.status(400).json({ message: 'Code incorrect.' });
    }

    // 🔒 Hache le nouveau mot de passe
    const newHashedPassword = await bcrypt.hash(newPassword, 10);

    // ✅ MET À JOUR SEULEMENT LE CHAMP "password" DANS LE JSONB
    const result = await pool.query(
      `UPDATE users
       SET data = jsonb_set(data, '{password}', $1, true)
       WHERE id = $2
       RETURNING id, data`,
      [JSON.stringify(newHashedPassword), userId] // 👈 Nouveau hash
    );

    if (result.rows.length === 0) {
      return res.status(400).json({ message: 'Utilisateur non trouvé.' });
    }

    // 🧹 Nettoie le code temporaire
    delete global.resetCodes[email];

    res.json({ message: 'Mot de passe mis à jour avec succès.' });
  } catch (err) {
    console.error('Erreur reset-password:', err);
    res.status(500).json({ message: 'Erreur serveur.' });
  }
});

// --- RESERVATIONS ---

// 📋 POST /api/reservations - Create new reservation
app.post('/api/reservations', async (req, res) => {
  const {
    user_id,
    hotel_id,
    check_in_date,
    check_out_date,
    guests,
    rooms,
    total_price,
    full_name,
    email,
    phone,
    special_requests
  } = req.body;

  // Validate required fields
  if (!user_id || !hotel_id || !check_in_date || !check_out_date || !guests || !rooms || !total_price) {
    return res.status(400).json({ message: 'Missing required fields' });
  }

  try {
    const result = await pool.query(
      `INSERT INTO reservations (
        user_id, hotel_id, reservation_date, check_in_date, check_out_date,
        guests, rooms, total_price, status, full_name, email, phone, special_requests
      ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
      RETURNING *`,
      [
        user_id,
        hotel_id,
        new Date(), // reservation_date (current timestamp)
        check_in_date,
        check_out_date,
        guests,
        rooms,
        total_price,
        'confirmed', // status
        full_name || '',
        email || '',
        phone || '',
        special_requests || ''
      ]
    );

    console.log('✅ Reservation created:', result.rows[0]);
    res.status(201).json({
      message: 'Reservation created successfully',
      reservation: result.rows[0]
    });
  } catch (err) {
    console.error('❌ Reservation error:', err);
    res.status(500).json({ message: 'Error creating reservation' });
  }
});

// 📋 GET /api/reservations/:user_id - Get user's reservations
app.get('/api/reservations/:user_id', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT
        r.*,
        h.data->>'name' as hotel_name,
        h.data->>'location' as hotel_location,
        h.data->>'image_url' as hotel_image
       FROM reservations r
       LEFT JOIN hotels h ON r.hotel_id = h.id
       WHERE r.user_id = $1
       ORDER BY r.created_at DESC`,
      [req.params.user_id]
    );

    res.json(result.rows);
  } catch (err) {
    console.error('❌ Get reservations error:', err);
    res.status(500).json({ message: 'Error fetching reservations' });
  }
});

// ✏️ PUT /api/reservations/:id - Update reservation
app.put('/api/reservations/:id', async (req, res) => {
  const { guests, rooms } = req.body;
  const reservationId = req.params.id;

  if (!guests || !rooms) {
    return res.status(400).json({ message: 'Guests and rooms are required' });
  }

  try {
    // First check if reservation exists and belongs to user
    const existingReservation = await pool.query(
      'SELECT * FROM reservations WHERE id = $1',
      [reservationId]
    );

    if (existingReservation.rows.length === 0) {
      return res.status(404).json({ message: 'Reservation not found' });
    }

    // Update the reservation
    const result = await pool.query(
      `UPDATE reservations
       SET guests = $1, rooms = $2, updated_at = CURRENT_TIMESTAMP
       WHERE id = $3
       RETURNING *`,
      [guests, rooms, reservationId]
    );

    console.log('✅ Reservation updated:', result.rows[0]);
    res.json({
      message: 'Reservation updated successfully',
      reservation: result.rows[0]
    });
  } catch (err) {
    console.error('❌ Update reservation error:', err);
    res.status(500).json({ message: 'Error updating reservation' });
  }
});

// ❌ DELETE /api/reservations/:id - Cancel reservation
app.delete('/api/reservations/:id', async (req, res) => {
  const reservationId = req.params.id;

  try {
    // First check if reservation exists
    const existingReservation = await pool.query(
      'SELECT * FROM reservations WHERE id = $1',
      [reservationId]
    );

    if (existingReservation.rows.length === 0) {
      return res.status(404).json({ message: 'Reservation not found' });
    }

    // Update reservation status to 'cancelled' instead of deleting
    const result = await pool.query(
      `UPDATE reservations
       SET status = 'cancelled', updated_at = CURRENT_TIMESTAMP
       WHERE id = $1
       RETURNING *`,
      [reservationId]
    );

    console.log('✅ Reservation cancelled:', result.rows[0]);
    res.json({
      message: 'Reservation cancelled successfully',
      reservation: result.rows[0]
    });
  } catch (err) {
    console.error('❌ Cancel reservation error:', err);
    res.status(500).json({ message: 'Error cancelling reservation' });
  }
});

// --- HOTELS ---

// 📋 GET /api/hotels
app.get('/api/hotels', async (req, res) => {
  try {
    const result = await pool.query('SELECT id, data FROM hotels ORDER BY id DESC');
    const hotels = result.rows.map(row => ({ id: row.id, ...row.data }));
    res.json(hotels);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Erreur chargement hôtels' });
  }
});

// 🔍 GET /api/hotels/:id
app.get('/api/hotels/:id', async (req, res) => {
  try {
    const result = await pool.query('SELECT id, data FROM hotels WHERE id = $1', [req.params.id]);
    if (result.rows.length === 0)
      return res.status(404).json({ error: 'Hôtel non trouvé' });
    res.json({ id: result.rows[0].id, ...result.rows[0].data });
  } catch (err) {
    res.status(500).json({ error: 'Erreur serveur' });
  }
});

// ➕ POST /api/hotels
app.post('/api/hotels', async (req, res) => {
  try {
    const result = await pool.query(
      'INSERT INTO hotels (data) VALUES ($1) RETURNING id',
      [req.body]
    );
    res.status(201).json({ id: result.rows[0].id, ...req.body });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// ✏️ PUT /api/hotels/:id
app.put('/api/hotels/:id', async (req, res) => {
  try {
    const result = await pool.query(
      'UPDATE hotels SET data = $1 WHERE id = $2 RETURNING id, data',
      [req.body, req.params.id]
    );
    if (result.rows.length === 0)
      return res.status(404).json({ error: 'Hôtel non trouvé' });
    res.json({ id: result.rows[0].id, ...result.rows[0].data });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// 🗑️ DELETE /api/hotels/:id
app.delete('/api/hotels/:id', async (req, res) => {
  try {
    const result = await pool.query('DELETE FROM hotels WHERE id = $1', [req.params.id]);
    if (result.rowCount === 0)
      return res.status(404).json({ error: 'Hôtel non trouvé' });
    res.json({ success: true });
  } catch (err) {
    res.status(400).json({ error: 'Erreur suppression' });
  }
});

// --- WISHLIST ---

// ➕ Ajouter à la wishlist
app.post('/api/wishlist', async (req, res) => {
  const { user_id, hotel_id } = req.body;
  if (!user_id || !hotel_id)
    return res.status(400).json({ message: 'user_id et hotel_id requis' });

  try {
    // Vérifier si déjà présent
    const existing = await pool.query(
      'SELECT * FROM wishlist WHERE user_id=$1 AND hotel_id=$2',
      [user_id, hotel_id]
    );
    if (existing.rows.length > 0)
      return res.status(409).json({ message: 'Déjà dans la wishlist' });

    // Insérer
    await pool.query(
      'INSERT INTO wishlist (user_id, hotel_id) VALUES ($1, $2)',
      [user_id, hotel_id]
    );

    // Retourner l'hôtel ajouté
    const result = await pool.query(
      `SELECT id, data->>'name' as name, data->>'location' as location,
              data->>'stars' as stars, data->>'image_url' as image_url,
              data->>'price_per_month' as price_per_month
       FROM hotels WHERE id=$1`,
      [hotel_id]
    );

    if (result.rows.length === 0)
      return res.status(404).json({ message: 'Hôtel non trouvé' });

    const h = result.rows[0];
    res.status(201).json({
      id: parseInt(h.id),
      name: h.name,
      location: h.location,
      stars: parseInt(h.stars),
      imageUrl: h.image_url,
      pricePerMonth: parseFloat(h.price_per_month),
    });
  } catch (err) {
    console.error('❌ Erreur ajout wishlist:', err);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// 📋 GET /api/wishlist - Get user's wishlist
app.get('/api/wishlist', async (req, res) => {
  const { user_id } = req.query;
  if (!user_id)
    return res.status(400).json({ message: 'user_id requis' });

  try {
    const result = await pool.query(
      `SELECT h.id,
              h.data->>'name' AS name,
              h.data->>'location' AS location,
              h.data->>'stars' AS stars,
              h.data->>'price_per_month' AS price_per_month,
              h.data->>'image_url' AS image_url
       FROM wishlist w
       JOIN hotels h ON w.hotel_id = h.id
       WHERE w.user_id = $1
       ORDER BY w.id DESC`,
      [user_id]
    );

    const hotels = result.rows.map(h => ({
      id: parseInt(h.id),
      name: h.name,
      location: h.location,
      stars: parseInt(h.stars),
      price_per_month: parseFloat(h.price_per_month),
      image_url: h.image_url,
    }));

    res.json(hotels);
  } catch (err) {
    console.error('❌ Erreur récupération wishlist:', err);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// ❌ Supprimer de la wishlist
app.delete('/api/wishlist', async (req, res) => {
  const { user_id, hotel_id } = req.query;
  if (!user_id || !hotel_id)
    return res.status(400).json({ message: 'user_id et hotel_id requis' });

  try {
    const result = await pool.query(
      'DELETE FROM wishlist WHERE user_id=$1 AND hotel_id=$2 RETURNING *',
      [user_id, hotel_id]
    );

    if (result.rows.length === 0)
      return res.status(404).json({ message: 'Élément non trouvé' });

    res.json({ success: true, deletedHotelId: parseInt(hotel_id) });
  } catch (err) {
    console.error('❌ Erreur suppression wishlist:', err);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// ▶️ Lancer le serveur
app.listen(PORT, '0.0.0.0', () => {
  console.log(`🚀 Server running on http://localhost:${PORT}`);
  console.log(`📱 From Android emulator: http://192.168.56.1:3000`);
});