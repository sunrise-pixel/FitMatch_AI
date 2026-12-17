import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { randomBytes, scryptSync, timingSafeEqual, createHmac } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

type Role = 'admin' | 'user';
type User = { id: string; name: string; email: string; passwordHash: string; role: Role; createdAt: string };
type Product = { id: string; title: string; subtitle: string; category: string; occasion: string; price: number; stock: number; tag: string; primaryImage: string; secondaryImage: string; createdAt: string; updatedAt: string };
type Order = { id: string; userId: string; items: { itemId: string; title: string; quantity: number; price: number }[]; total: number; paymentMethod: string; paymentStatus: string; status: string; resiNumber: string; trackingHistory: { status: string; description: string; timestamp: string; location?: string }[]; createdAt: string };
type Store = { users: User[]; products: Product[]; orders: Order[] };

@Injectable()
export class AppService {
  private readonly dataDir = join(process.cwd(), 'data');
  private readonly dataFile = join(this.dataDir, 'fitmatch.json');
  private store: Store;
  private sessions = new Map<string, { userId: string; role: Role }>();

  constructor() {
    if (!existsSync(this.dataDir)) mkdirSync(this.dataDir, { recursive: true });
    this.store = this.loadStore();
    this.seed();
  }

  private loadStore(): Store {
    try {
      if (existsSync(this.dataFile)) return JSON.parse(readFileSync(this.dataFile, 'utf8')) as Store;
    } catch { /* corrupted or first-run file: initialize a fresh store */ }
    return { users: [], products: [], orders: [] };
  }

  private save() { writeFileSync(this.dataFile, JSON.stringify(this.store, null, 2)); }
  private id(prefix: string) { return `${prefix}-${randomBytes(5).toString('hex').toUpperCase()}`; }
  private hashPassword(password: string, salt = randomBytes(16).toString('hex')) {
    return `${salt}:${scryptSync(password, salt, 64).toString('hex')}`;
  }
  private verifyPassword(password: string, stored: string) {
    const [salt, hash] = stored.split(':');
    if (!salt || !hash) return false;
    const actual = scryptSync(password, salt, 64);
    const expected = Buffer.from(hash, 'hex');
    return actual.length === expected.length && timingSafeEqual(actual, expected);
  }
  private safeUser(user: User) { return { id: user.id, name: user.name, email: user.email, role: user.role, createdAt: user.createdAt }; }

  private seed() {
    const adminEmail = (process.env.ADMIN_SECRET_EMAIL || 'admin@fitmatch.ai').toLowerCase();
    if (!this.store.users.some(u => u.email === adminEmail)) {
      this.store.users.push({ id: this.id('USR'), name: 'Administrator', email: adminEmail, passwordHash: this.hashPassword(process.env.ADMIN_SECRET_PASSWORD || 'admin123'), role: 'admin', createdAt: new Date().toISOString() });
    }
    const demoEmail = 'demo@fitmatch.ai';
    if (!this.store.users.some(u => u.email === demoEmail)) {
      this.store.users.push({ id: this.id('USR'), name: 'Maula Adiba', email: demoEmail, passwordHash: this.hashPassword('password123'), role: 'user', createdAt: new Date().toISOString() });
    }
    if (this.store.products.length === 0) {
      const now = new Date().toISOString();
      this.store.products = [
        { id: 'PRD-001', title: 'Casual Earth Tone Set', subtitle: 'Nyaman untuk kuliah dan jalan santai', category: 'Casual', occasion: 'Kuliah', price: 285000, stock: 10, tag: 'Pilihan AI', primaryImage: 'https://images.unsplash.com/photo-1529139574466-a303027c1d8b?w=800&auto=format&fit=crop', secondaryImage: 'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?w=800&auto=format&fit=crop', createdAt: now, updatedAt: now },
        { id: 'PRD-002', title: 'Clean & Minimalist', subtitle: 'Simpel, rapi, dan mudah dipadukan untuk kerja', category: 'Minimalist', occasion: 'Kerja', price: 320000, stock: 7, tag: 'Trending', primaryImage: 'https://images.unsplash.com/photo-1483985988355-763728e1935b?w=800&auto=format&fit=crop', secondaryImage: 'https://images.unsplash.com/photo-1490481651871-ab68de25d43d?w=800&auto=format&fit=crop', createdAt: now, updatedAt: now },
        { id: 'PRD-003', title: 'Urban Streetwear Hoodie Set', subtitle: 'Tampil santai dan keren saat nongkrong', category: 'Streetwear', occasion: 'Nongkrong', price: 310000, stock: 8, tag: 'Favorit', primaryImage: 'https://images.unsplash.com/photo-1523398002811-999ca8dec234?w=800&auto=format&fit=crop', secondaryImage: 'https://images.unsplash.com/photo-1512436991641-6745cdb1723f?w=800&auto=format&fit=crop', createdAt: now, updatedAt: now },
        { id: 'PRD-004', title: 'Classic Formal Blazer Look', subtitle: 'Elegan dan profesional untuk acara formal', category: 'Formal', occasion: 'Formal', price: 450000, stock: 5, tag: 'Formal', primaryImage: 'https://images.unsplash.com/photo-1507679799987-c73779587ccf?w=800&auto=format&fit=crop', secondaryImage: 'https://images.unsplash.com/photo-1594938298603-c8148c4dae35?w=800&auto=format&fit=crop', createdAt: now, updatedAt: now },
      ];
    }
    this.save();
  }

  getHealth() { return { status: 'ok', service: 'fitmatch-ai-backend', timestamp: new Date().toISOString() }; }
  getProducts() { return { items: this.store.products }; }
  getProduct(id: string) { const p = this.store.products.find(x => x.id === id); if (!p) throw new NotFoundException('Produk tidak ditemukan.'); return p; }

  register(name = '', email = '', password = '') {
    name = name.trim(); email = email.trim().toLowerCase();
    if (name.length < 3) throw new BadRequestException('Nama minimal 3 karakter.');
    if (!/^\S+@\S+\.\S+$/.test(email)) throw new BadRequestException('Format email tidak valid.');
    if (password.length < 6) throw new BadRequestException('Kata sandi minimal 6 karakter.');
    if (this.store.users.some(u => u.email === email)) throw new ConflictException('Email sudah terdaftar.');
    const user: User = { id: this.id('USR'), name, email, passwordHash: this.hashPassword(password), role: 'user', createdAt: new Date().toISOString() };
    this.store.users.push(user); this.save();
    return this.createSession(user);
  }

  login(email = '', password = '', expectedRole?: string) {
    email = email.trim().toLowerCase();
    const user = this.store.users.find(u => u.email === email);
    if (!user || !this.verifyPassword(password, user.passwordHash)) throw new UnauthorizedException('Email atau kata sandi salah.');
    if (expectedRole && expectedRole !== user.role) throw new UnauthorizedException(expectedRole === 'admin' ? 'Akun ini bukan akun Admin.' : 'Akun ini memiliki akses Admin.');
    return this.createSession(user);
  }

  private createSession(user: User) {
    const token = randomBytes(32).toString('hex');
    this.sessions.set(token, { userId: user.id, role: user.role });
    return { ok: true, token, tokenType: 'Bearer', user: this.safeUser(user) };
  }
  authenticate(authorization?: string, requiredRole?: Role) {
    const token = authorization?.startsWith('Bearer ') ? authorization.slice(7) : '';
    const session = this.sessions.get(token);
    if (!session) throw new UnauthorizedException('Token tidak valid atau sesi telah berakhir.');
    if (requiredRole && session.role !== requiredRole) throw new UnauthorizedException('Akses hanya untuk Admin.');
    const user = this.store.users.find(u => u.id === session.userId);
    if (!user) throw new UnauthorizedException('Akun tidak ditemukan.');
    return user;
  }
  logout(authorization?: string) { const token = authorization?.startsWith('Bearer ') ? authorization.slice(7) : ''; this.sessions.delete(token); return { ok: true, message: 'Berhasil keluar.' }; }
  getProfile(user: User) { return this.safeUser(user); }

  createProduct(body: Partial<Product>) {
    const product = this.validateProduct(body);
    const now = new Date().toISOString();
    const saved: Product = { ...product, id: this.id('PRD'), createdAt: now, updatedAt: now };
    this.store.products.unshift(saved); this.save(); return saved;
  }
  updateProduct(id: string, body: Partial<Product>) {
    const index = this.store.products.findIndex(p => p.id === id);
    if (index < 0) throw new NotFoundException('Produk tidak ditemukan.');
    const old = this.store.products[index];
    const updated = this.validateProduct({ ...old, ...body });
    this.store.products[index] = { ...old, ...updated, id, createdAt: old.createdAt, updatedAt: new Date().toISOString() };
    this.save(); return this.store.products[index];
  }
  deleteProduct(id: string) {
    const before = this.store.products.length; this.store.products = this.store.products.filter(p => p.id !== id);
    if (before === this.store.products.length) throw new NotFoundException('Produk tidak ditemukan.');
    this.save(); return { ok: true, message: 'Produk berhasil dihapus.' };
  }
  private validateProduct(body: Partial<Product>) {
    const title = String(body.title || '').trim();
    const price = Number(body.price); const stock = Number(body.stock);
    if (!title) throw new BadRequestException('Nama produk wajib diisi.');
    if (!Number.isFinite(price) || price < 0) throw new BadRequestException('Harga produk tidak valid.');
    if (!Number.isInteger(stock) || stock < 0) throw new BadRequestException('Stok harus bilangan bulat minimal 0.');
    return { title, subtitle: String(body.subtitle || ''), category: String(body.category || 'Casual'), occasion: String(body.occasion || 'Kuliah'), price, stock, tag: String(body.tag || ''), primaryImage: String(body.primaryImage || ''), secondaryImage: String(body.secondaryImage || '') };
  }

  checkout(user: User, body: { items?: { itemId?: string; quantity?: number }[]; paymentMethod?: string }) {
    if (!Array.isArray(body.items) || body.items.length === 0) throw new BadRequestException('Keranjang masih kosong.');
    const prepared = body.items.map(line => {
      const product = this.store.products.find(p => p.id === line.itemId);
      const quantity = Number(line.quantity);
      if (!product) throw new NotFoundException(`Produk ${line.itemId} tidak ditemukan.`);
      if (!Number.isInteger(quantity) || quantity < 1) throw new BadRequestException('Jumlah produk tidak valid.');
      if (product.stock < quantity) throw new BadRequestException(`Stok ${product.title} tidak mencukupi.`);
      return { product, quantity };
    });
    const now = new Date().toISOString();
    const items = prepared.map(({ product, quantity }) => ({ itemId: product.id, title: product.title, quantity, price: product.price }));
    const total = items.reduce((sum, item) => sum + item.price * item.quantity, 0);
    for (const { product, quantity } of prepared) product.stock -= quantity;
    const order: Order = { id: this.id('ORD'), userId: user.id, items, total, paymentMethod: String(body.paymentMethod || 'Transfer Bank'), paymentStatus: 'Menunggu Pembayaran', status: 'Diproses', resiNumber: `FM${Date.now()}`, trackingHistory: [{ status: 'Pesanan dibuat', description: 'Pesanan berhasil dibuat dan menunggu proses.', timestamp: now, location: 'FitMatch AI' }], createdAt: now };
    this.store.orders.unshift(order); this.save(); return order;
  }
  getOrders(user: User) { const items = user.role === 'admin' ? this.store.orders : this.store.orders.filter(o => o.userId === user.id); return { items }; }
  updateOrderStatus(id: string, status: string) {
    const allowed = ['Diproses', 'Dikemas', 'Dikirim', 'Selesai', 'Dibatalkan'];
    if (!allowed.includes(status)) throw new BadRequestException(`Status harus salah satu: ${allowed.join(', ')}.`);
    const order = this.store.orders.find(o => o.id === id); if (!order) throw new NotFoundException('Pesanan tidak ditemukan.');
    order.status = status; const now = new Date().toISOString();
    order.trackingHistory.push({ status, description: `Status pesanan diperbarui menjadi ${status}.`, timestamp: now, location: status === 'Dikirim' ? 'Dalam perjalanan' : 'Pusat pemrosesan FitMatch' });
    this.save(); return order;
  }

  getRecommendation(occasion = 'Kasual', mood = 'Santai') { return { recommendation: `Rekomendasi outfit ${occasion} dengan nuansa ${mood} siap dipadukan dari lemari pakaianmu.` }; }

async chatWithAi(body: {
  message?: string;
  wardrobeItems?: string[];
  catalogItems?: string[];
  imageBase64?: string;
  imageMimeType?: string;
}) {
  const apiUrl = process.env.AI_API_URL;
  const apiKey = process.env.AI_API_KEY;

  if (!apiUrl || !apiKey) {
    throw new Error('Konfigurasi Gemini belum tersedia di backend/.env');
  }

  const message = String(body.message || 'Bantu analisis pakaian ini.');

  const prompt = `
Kamu adalah FitBot, asisten fashion FitMatch AI.
Jawab menggunakan Bahasa Indonesia yang ramah dan jelas.

Koleksi lemari pengguna:
${(body.wardrobeItems || []).join(', ')}

Katalog produk:
${(body.catalogItems || []).join(', ')}

Pertanyaan pengguna:
${message}

Bantu rekomendasikan outfit dan produk yang relevan.
Jangan mengarang produk atau harga yang tidak ada dalam katalog.
`;

  const parts: any[] = [{ text: prompt }];

  if (body.imageBase64) {
    parts.push({
      inlineData: {
        mimeType: body.imageMimeType || 'image/jpeg',
        data: body.imageBase64,
      },
    });
  }

  const response = await fetch(`${apiUrl}?key=${apiKey}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      contents: [{ parts }],
      generationConfig: { temperature: 0.7 },
    }),
    signal: AbortSignal.timeout(30000),
  });

  const data: any = await response.json();

  if (!response.ok) {
    throw new Error(data?.error?.message || `Gemini error ${response.status}`);
  }

  const answer = data?.candidates?.[0]?.content?.parts
    ?.map((part: any) => part.text || '')
    .join('\n')
    .trim();

  if (!answer) {
    throw new Error('Gemini tidak memberikan jawaban.');
  }

  return { answer };
}


  async getBmkgAndMapsWeather(lat?: string, lon?: string, adm4 = '33.76.01.1001') {
    let locationName = 'Tegal, Jawa Tengah'; const latitude = lat || '-6.8694'; const longitude = lon || '109.1402';
    const mapsKey = process.env.GOOGLE_MAPS_API_KEY;
    if (mapsKey && lat && lon) { try { const r = await fetch(`https://maps.googleapis.com/maps/api/geocode/json?latlng=${lat},${lon}&key=${mapsKey}&language=id`); const j: any = await r.json(); locationName = j?.results?.[0]?.formatted_address || locationName; } catch {} }
    try {
      const r = await fetch(`https://api.bmkg.go.id/publik/prakiraan-cuaca?adm4=${encodeURIComponent(adm4)}`); const j: any = await r.json();
      const cuaca = j?.data?.[0]?.cuaca?.[0]?.[0]; const lokasi = j?.lokasi;
      if (lokasi?.kotkab && locationName === 'Tegal, Jawa Tengah') locationName = `${lokasi.kecamatan || ''}, ${lokasi.kotkab}`.replace(/^,\s*/, '');
      if (cuaca) return { source: 'BMKG', location: locationName, lat: latitude, lon: longitude, temperature: cuaca.t ?? 29, weatherDesc: cuaca.weather_desc ?? 'Tidak diketahui', humidity: cuaca.hu ?? 75 };
    } catch {}
    return { source: 'Fallback', location: locationName, lat: latitude, lon: longitude, temperature: 29, weatherDesc: 'Data cuaca belum tersedia', humidity: 75 };
  }
}
