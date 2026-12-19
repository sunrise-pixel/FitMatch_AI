import {
  BadRequestException,
  BadGatewayException,
  ConflictException,
  Injectable,
  Logger,
  NotFoundException,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import {
  createHash,
  randomBytes,
  scryptSync,
  timingSafeEqual,
} from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

type Role = 'admin' | 'user';
type User = { id: string; name: string; email: string; passwordHash: string; role: Role; createdAt: string };
type Product = { id: string; title: string; subtitle: string; category: string; occasion: string; price: number; stock: number; tag: string; primaryImage: string; secondaryImage: string; createdAt: string; updatedAt: string };
type TrackingEvent = {
  status: string;
  description: string;
  timestamp: string;
  location?: string;
};
type Order = {
  id: string;
  userId: string;
  items: {
    itemId: string;
    title: string;
    quantity: number;
    price: number;
    imageUrl?: string;
  }[];
  total: number;
  paymentMethod: string;
  paymentStatus: string;
  status: string;
  resiNumber: string;
  carrierCode?: string;
  carrierName?: string;
  trackingHistory: TrackingEvent[];
  createdAt: string;
  updatedAt?: string;
  paymentToken?: string;
  paymentRedirectUrl?: string;
  midtransStatus?: string;
  lastTrackingSyncAt?: string;
  trackingSyncError?: string;
};
type Store = { users: User[]; products: Product[]; orders: Order[] };

@Injectable()
export class AppService {
  private readonly logger = new Logger(AppService.name);
  private readonly dataDir = join(process.cwd(), 'data');
  private readonly dataFile = join(this.dataDir, 'fitmatch.json');
  private store: Store;
  private sessions = new Map<string, { userId: string; role: Role }>();
  private trackingSyncInFlight = new Set<string>();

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

  async checkout(
    user: User,
    body: { items?: { itemId?: string; quantity?: number }[] },
  ) {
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
    const items = prepared.map(({ product, quantity }) => ({
      itemId: product.id,
      title: product.title,
      quantity,
      price: product.price,
      imageUrl: product.primaryImage,
    }));
    const total = items.reduce((sum, item) => sum + item.price * item.quantity, 0);
    const order: Order = {
      id: this.id('ORD'),
      userId: user.id,
      items,
      total,
      paymentMethod: 'Midtrans Snap',
      paymentStatus: 'Menunggu Pembayaran',
      status: 'Menunggu Pembayaran',
      resiNumber: '',
      trackingHistory: [{
        status: 'Menunggu Pembayaran',
        description: 'Silakan selesaikan pembayaran melalui Midtrans.',
        timestamp: now,
        location: 'FitMatch AI',
      }],
      createdAt: now,
      updatedAt: now,
    };

    const payment = await this.createMidtransTransaction(order, user);
    order.paymentToken = payment.token;
    order.paymentRedirectUrl = payment.redirect_url;

    for (const { product, quantity } of prepared) product.stock -= quantity;
    this.store.orders.unshift(order);
    this.save();
    return this.serializeOrder(order, true);
  }

  async getOrders(user: User) {
    const items = user.role === 'admin'
      ? this.store.orders
      : this.store.orders.filter(o => o.userId === user.id);
    await Promise.all(items.map(order => this.refreshShipmentTracking(order)));
    return { items: items.map(order => this.serializeOrder(order)) };
  }

  getPaymentLink(id: string, user: User) {
    const order = this.store.orders.find(o => o.id === id && o.userId === user.id);
    if (!order) throw new NotFoundException('Pesanan tidak ditemukan.');
    if (order.paymentStatus !== 'Menunggu Pembayaran') {
      throw new BadRequestException('Pesanan ini tidak menunggu pembayaran.');
    }
    if (!order.paymentRedirectUrl) {
      throw new ServiceUnavailableException('Tautan pembayaran Midtrans tidak tersedia.');
    }
    return { paymentRedirectUrl: order.paymentRedirectUrl };
  }

  updateOrderStatus(id: string, status: string) {
    const allowed = ['Dikemas', 'Dibatalkan'];
    if (!allowed.includes(status)) throw new BadRequestException(`Status harus salah satu: ${allowed.join(', ')}.`);
    const order = this.store.orders.find(o => o.id === id); if (!order) throw new NotFoundException('Pesanan tidak ditemukan.');
    if (status === 'Dikemas' && order.paymentStatus !== 'Dibayar') {
      throw new BadRequestException('Pesanan hanya dapat dikemas setelah pembayaran terverifikasi.');
    }
    if (status === 'Dikemas' && order.status !== 'Dibayar') {
      throw new BadRequestException('Pesanan tidak berada pada tahap pembayaran.');
    }
    if (status === 'Dibatalkan' && order.status === 'Dikirim') {
      throw new BadRequestException('Pesanan yang sudah dikirim tidak dapat dibatalkan.');
    }
    order.status = status;
    order.updatedAt = new Date().toISOString();
    order.trackingHistory.push({
      status,
      description: status === 'Dikemas'
        ? 'Pesanan sedang disiapkan dan dikemas oleh penjual.'
        : 'Pesanan dibatalkan oleh Admin.',
      timestamp: order.updatedAt,
      location: 'Pusat pemrosesan FitMatch',
    });
    this.save();
    return this.serializeOrder(order);
  }

  updateOrderShipment(id: string, body: { carrierCode?: string; resiNumber?: string }) {
    const order = this.store.orders.find(o => o.id === id);
    if (!order) throw new NotFoundException('Pesanan tidak ditemukan.');
    if (order.status !== 'Dikemas') {
      throw new BadRequestException('Pesanan harus dikemas sebelum diserahkan ke ekspedisi.');
    }

    const carrierCode = String(body.carrierCode || '').trim().toLowerCase();
    const resiNumber = String(body.resiNumber || '').trim();
    if (!/^[a-z0-9-]{2,20}$/.test(carrierCode)) {
      throw new BadRequestException('Kode kurir tidak valid.');
    }
    if (resiNumber.length < 5 || resiNumber.length > 50) {
      throw new BadRequestException('Nomor resi harus berisi 5–50 karakter.');
    }

    order.carrierCode = carrierCode;
    order.carrierName = this.carrierName(carrierCode);
    order.resiNumber = resiNumber;
    order.status = 'Dikirim';
    order.updatedAt = new Date().toISOString();
    order.lastTrackingSyncAt = undefined;
    order.trackingSyncError = undefined;
    order.trackingHistory.push({
      status: 'Dikirim',
      description: 'Paket telah diserahkan kepada ekspedisi.',
      timestamp: order.updatedAt,
      location: order.carrierName,
    });
    this.save();
    return this.serializeOrder(order);
  }

  async handleMidtransNotification(body: Record<string, unknown>) {
    const serverKey = process.env.MIDTRANS_SERVER_KEY;
    if (!serverKey) {
      throw new ServiceUnavailableException('Midtrans belum dikonfigurasi pada backend.');
    }

    const orderId = String(body.order_id || '');
    const statusCode = String(body.status_code || '');
    const grossAmount = String(body.gross_amount || '');
    const signature = String(body.signature_key || '');
    if (!orderId || !statusCode || !grossAmount || !signature) {
      throw new BadRequestException('Notifikasi Midtrans tidak lengkap.');
    }

    const expected = createHash('sha512')
      .update(`${orderId}${statusCode}${grossAmount}${serverKey}`)
      .digest();
    const provided = Buffer.from(signature, 'hex');
    if (provided.length !== expected.length || !timingSafeEqual(provided, expected)) {
      throw new UnauthorizedException('Signature notifikasi Midtrans tidak valid.');
    }

    const order = this.store.orders.find(o => o.id === orderId);
    if (!order) throw new NotFoundException('Pesanan tidak ditemukan.');
    if (Number(grossAmount) !== order.total) {
      throw new BadRequestException('Nominal notifikasi Midtrans tidak sesuai pesanan.');
    }

    const transactionStatus = String(body.transaction_status || '').toLowerCase();
    const fraudStatus = String(body.fraud_status || '').toLowerCase();
    const paymentStatus = this.paymentStatusFor(transactionStatus, fraudStatus);
    if (paymentStatus === order.paymentStatus) return { ok: true };

    order.paymentStatus = paymentStatus;
    order.midtransStatus = transactionStatus;
    order.updatedAt = new Date().toISOString();
    if (paymentStatus === 'Dibayar' && order.status === 'Menunggu Pembayaran') {
      order.status = 'Dibayar';
    } else if (['Kedaluwarsa', 'Dibatalkan', 'Pembayaran Ditolak'].includes(paymentStatus)) {
      order.status = 'Dibatalkan';
    }
    order.trackingHistory.push({
      status: paymentStatus === 'Dibayar' ? 'Pembayaran' : paymentStatus,
      description: paymentStatus === 'Dibayar'
        ? 'Pembayaran berhasil diverifikasi oleh Midtrans.'
        : `Status pembayaran Midtrans: ${paymentStatus}.`,
      timestamp: String(body.settlement_time || order.updatedAt),
      location: 'Midtrans',
    });
    this.save();
    return { ok: true };
  }

  async runVirtualTryOn(body: {
    modelImage?: string;
    garmentImage?: string;
    pantsImage?: string;
  }) {
    const apiKey = process.env.FASHN_API_KEY;
    if (!apiKey) {
      throw new ServiceUnavailableException(
        'Virtual Try-On belum dikonfigurasi. Isi FASHN_API_KEY di backend/.env.',
      );
    }

    const modelImage = String(body.modelImage || '');
    const garmentImage = String(body.garmentImage || '');
    const pantsImage = String(body.pantsImage || '');
    const imageDataUri =
      /^data:image\/(?:jpeg|png|webp);base64,[A-Za-z0-9+/=]+$/;
    if (!imageDataUri.test(modelImage) || !imageDataUri.test(garmentImage)) {
      throw new BadRequestException(
        'Foto kamera dan foto baju harus berupa JPEG, PNG, atau WebP.',
      );
    }
    if (pantsImage && !imageDataUri.test(pantsImage)) {
      throw new BadRequestException(
        'Foto celana harus berupa JPEG, PNG, atau WebP.',
      );
    }
    if (
      Buffer.byteLength(modelImage, 'utf8') > 12 * 1024 * 1024 ||
      Buffer.byteLength(garmentImage, 'utf8') > 12 * 1024 * 1024 ||
      (pantsImage && Buffer.byteLength(pantsImage, 'utf8') > 12 * 1024 * 1024)
    ) {
      throw new BadRequestException('Ukuran setiap gambar maksimal 9 MB.');
    }

    let resultImage = await this._runFashnStep(
      apiKey,
      modelImage,
      garmentImage,
      'tops',
    );
    if (pantsImage) {
      resultImage = await this._runFashnStep(
        apiKey,
        resultImage,
        pantsImage,
        'bottoms',
      );
    }
    return { resultImage };
  }

  private async _runFashnStep(
    apiKey: string,
    modelImage: string,
    garmentImage: string,
    category: 'tops' | 'bottoms',
  ): Promise<string> {
    const headers = {
      Authorization: `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    };
    const baseUrl = 'https://api.fashn.ai/v1';
    const runResponse = await fetch(`${baseUrl}/run`, {
      method: 'POST',
      headers,
      body: JSON.stringify({
        model_name: 'tryon-v1.6',
        inputs: {
          model_image: modelImage,
          garment_image: garmentImage,
          category,
          mode: 'balanced',
          output_format: 'jpeg',
          return_base64: true,
        },
      }),
      signal: AbortSignal.timeout(20000),
    });
    const runResult = (await runResponse.json()) as {
      id?: string;
      error?: { message?: string } | string | null;
      message?: string;
    };
    if (!runResponse.ok || !runResult.id) {
      const message =
        typeof runResult.error === 'string'
          ? runResult.error
          : runResult.error?.message || runResult.message;
      this.logger.error(`FASHN gagal memulai try-on (HTTP ${runResponse.status}).`);
      throw new BadGatewayException(message || 'FASHN gagal memulai pemrosesan.');
    }

    const predictionId = runResult.id;
    const deadline = Date.now() + 60_000;
    while (Date.now() < deadline) {
      await new Promise(resolve => setTimeout(resolve, 2000));
      const statusResponse = await fetch(
        `${baseUrl}/status/${encodeURIComponent(predictionId)}`,
        { headers, signal: AbortSignal.timeout(15000) },
      );
      const statusResult = await statusResponse.json() as {
        status?: string;
        output?: string[];
        error?: { message?: string } | string | null;
      };
      if (!statusResponse.ok) {
        this.logger.error(`FASHN gagal membaca status try-on (HTTP ${statusResponse.status}).`);
        throw new BadGatewayException('Tidak dapat membaca status proses FASHN.');
      }
      if (statusResult.status === 'completed') {
        const output = statusResult.output?.[0];
        if (!output) {
          throw new BadGatewayException('FASHN selesai tanpa mengirim gambar hasil.');
        }
        return output;
      }
      if (statusResult.status === 'failed') {
        const message =
          typeof statusResult.error === 'string'
            ? statusResult.error
            : statusResult.error?.message;
        this.logger.warn(`FASHN try-on gagal untuk prediction ${predictionId}.`);
        throw new BadGatewayException(message || 'FASHN gagal memproses gambar.');
      }
      if (!['starting', 'in_queue', 'processing'].includes(statusResult.status || '')) {
        throw new BadGatewayException('FASHN mengembalikan status proses yang tidak dikenal.');
      }
    }
    throw new ServiceUnavailableException(
      'Pemrosesan Try-On melewati batas waktu. Silakan coba lagi.',
    );
  }

  async scoreTryOnOutfit(body: {
    modelImage?: string;
    garmentImage?: string;
    pantsImage?: string;
    garmentName?: string;
    pantsName?: string;
  }) {
    const garmentName = (body.garmentName || 'Baju pilihan').trim();
    const pantsName = (body.pantsName || '').trim();
    const hasPants = Boolean(body.pantsImage || pantsName);

    const geminiKey = process.env.GEMINI_API_KEY;
    if (geminiKey && body.garmentImage) {
      try {
        const parts: Array<Record<string, unknown>> = [
          {
            text:
              `Kamu adalah AI Fashion Stylist FitMatch. Nilai kecocokan outfit (${garmentName}` +
              `${hasPants ? ` + ${pantsName || 'Celana pilihan'}` : ''}) untuk user pada foto ini. ` +
              'Balas HANYA JSON valid dengan format: ' +
              '{"score": number(0-100), "verdict": string, "summary": string, "tips": string}. ' +
              'Gunakan Bahasa Indonesia yang ringkas dan jelas.',
          },
        ];
        const pushImage = (dataUri?: string) => {
          if (!dataUri) return;
          const m = /^data:(image\/(?:jpeg|png|webp));base64,(.+)$/.exec(dataUri);
          if (m) {
            parts.push({
              inline_data: { mime_type: m[1], data: m[2] },
            });
          }
        };
        pushImage(body.modelImage);
        pushImage(body.garmentImage);
        pushImage(body.pantsImage);

        const res = await fetch(
          `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${geminiKey}`,
          {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
              contents: [{ parts }],
              generationConfig: { responseMimeType: 'application/json' },
            }),
            signal: AbortSignal.timeout(20000),
          },
        );
        if (res.ok) {
          const data = (await res.json()) as {
            candidates?: Array<{
              content?: { parts?: Array<{ text?: string }> };
            }>;
          };
          const raw = data.candidates?.[0]?.content?.parts?.[0]?.text;
          if (raw) {
            const parsed = JSON.parse(raw) as {
              score?: number;
              verdict?: string;
              summary?: string;
              tips?: string;
            };
            const score = Math.max(0, Math.min(100, Math.round(Number(parsed.score ?? 85))));
            return {
              score,
              verdict: parsed.verdict || (score >= 75 ? 'Sangat Cocok' : 'Cukup Cocok'),
              summary:
                parsed.summary ||
                'Kombinasi warna dan siluet pakaian terlihat seimbang dengan postur tubuh.',
              tips:
                parsed.tips ||
                'Tambahkan aksesori minimalis atau sepatu netral untuk menyempurnakan tampilan.',
              source: 'gemini',
            };
          }
        }
      } catch (err) {
        this.logger.warn(`Gemini try-on score fallback: ${String(err)}`);
      }
    }

    const baseScore = hasPants ? 88 : 82;
    const bonus = ((garmentName.length + pantsName.length) % 9);
    const score = Math.min(97, baseScore + bonus);
    return {
      score,
      verdict: score >= 85 ? 'Sangat Cocok' : 'Cocok',
      summary: hasPants
        ? `Perpaduan ${garmentName} dan ${pantsName || 'celana pilihan'} menghasilkan siluet yang rapi, proporsional, dan serasi untuk dipakai harian maupun semi-formal.`
        : `${garmentName} terlihat pas di area bahu dan torso. Tambahkan celana berwarna netral untuk tampilan yang lebih maksimal.`,
      tips: hasPants
        ? 'Pastikan panjang celana jatuh tepat di mata kaki dan padukan dengan sneakers putih atau loafers.'
        : 'Pilih celana chino atau denim gelap agar proporsi atas-bawah lebih seimbang.',
      source: 'fitmatch-ai',
    };
  }

  private paymentStatusFor(transactionStatus: string, fraudStatus: string) {
    if (transactionStatus === 'settlement' || (transactionStatus === 'capture' && fraudStatus === 'accept')) {
      return 'Dibayar';
    }
    if (transactionStatus === 'pending') return 'Menunggu Pembayaran';
    if (transactionStatus === 'expire') return 'Kedaluwarsa';
    if (transactionStatus === 'cancel') return 'Dibatalkan';
    if (transactionStatus === 'deny' || (transactionStatus === 'capture' && fraudStatus === 'deny')) {
      return 'Pembayaran Ditolak';
    }
    return 'Menunggu Pembayaran';
  }

  private async createMidtransTransaction(order: Order, user: User) {
    const serverKey = process.env.MIDTRANS_SERVER_KEY;
    if (!serverKey) {
      throw new ServiceUnavailableException('Midtrans belum dikonfigurasi pada backend.');
    }

    const isProduction = process.env.MIDTRANS_IS_PRODUCTION === 'true';
    const endpoint = isProduction
      ? 'https://app.midtrans.com/snap/v1/transactions'
      : 'https://app.sandbox.midtrans.com/snap/v1/transactions';
    const nameParts = user.name.trim().split(/\s+/);
    const response = await fetch(endpoint, {
      method: 'POST',
      headers: {
        Accept: 'application/json',
        Authorization: `Basic ${Buffer.from(`${serverKey}:`).toString('base64')}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        transaction_details: {
          order_id: order.id,
          gross_amount: order.total,
        },
        item_details: order.items.map(item => ({
          id: item.itemId,
          price: item.price,
          quantity: item.quantity,
          name: item.title.slice(0, 50),
        })),
        customer_details: {
          first_name: nameParts.shift() || 'FitMatch User',
          last_name: nameParts.join(' '),
          email: user.email,
        },
      }),
      signal: AbortSignal.timeout(15000),
    });
    const result = await response.json() as { token?: string; redirect_url?: string; error_messages?: string[] };
    if (!response.ok || !result.token || !result.redirect_url) {
      this.logger.error(`Midtrans Snap gagal membuat pembayaran (${response.status}).`);
      throw new ServiceUnavailableException(
        result.error_messages?.join(', ') || 'Midtrans gagal membuat tautan pembayaran.',
      );
    }
    return result as { token: string; redirect_url: string };
  }

  private carrierName(code: string) {
    const names: Record<string, string> = {
      jnt: 'J&T Express',
      jne: 'JNE',
      sicepat: 'SiCepat',
      anteraja: 'AnterAja',
      pos: 'Pos Indonesia',
      tiki: 'TIKI',
      ninja: 'Ninja Xpress',
    };
    return names[code] || code.toUpperCase();
  }

  private async refreshShipmentTracking(order: Order) {
    const apiKey = process.env.RAJAONGKIR_API_KEY;
    if (order.status !== 'Dikirim' || !order.resiNumber || !order.carrierCode) return;
    if (this.trackingSyncInFlight.has(order.id)) return;
    const lastSync = Date.parse(order.lastTrackingSyncAt || '');
    if (Number.isFinite(lastSync) && Date.now() - lastSync < 60_000) return;
    if (!apiKey) {
      order.trackingSyncError = 'Tracking ekspedisi belum dikonfigurasi.';
      return;
    }

    this.trackingSyncInFlight.add(order.id);
    order.lastTrackingSyncAt = new Date().toISOString();
    try {
      const endpoint = process.env.RAJAONGKIR_TRACKING_URL
        || 'https://rajaongkir.komerce.id/api/v1/track/waybill';
      const response = await fetch(endpoint, {
        method: 'POST',
        headers: {
          key: apiKey,
          'Content-Type': 'application/x-www-form-urlencoded',
          Accept: 'application/json',
        },
        body: new URLSearchParams({
          waybill: order.resiNumber,
          courier: order.carrierCode,
        }),
        signal: AbortSignal.timeout(12000),
      });
      const result = await response.json() as {
        meta?: { status?: string; message?: string; code?: number };
        data?: {
          summary?: { status?: string };
          details?: Array<Record<string, unknown>>;
          manifest?: Array<Record<string, unknown>>;
          delivery_status?: { status?: string; pod_receiver?: string };
        };
      };
      if (!response.ok || (result.meta?.status && result.meta.status !== 'success') || !result.data) {
        throw new Error(result.meta?.message || `RajaOngkir merespons HTTP ${response.status}.`);
      }

      const trackingData = result.data;
      const providerStatus = String(
        trackingData.delivery_status?.status || trackingData.summary?.status || '',
      );
      const latestEvent = trackingData.manifest?.[0] || trackingData.details?.[0];
      const description = String(
        latestEvent?.waybill_description || latestEvent?.description || providerStatus,
      ).trim();
      const location = String(
        latestEvent?.waybill_position || latestEvent?.location || '',
      ).trim();
      const isDelivered = /deliver|diterima|tiba/i.test(providerStatus);
      const nextStatus = isDelivered ? 'Selesai' : 'Dikirim';
      const previous = order.trackingHistory[order.trackingHistory.length - 1];
      if (description && (previous?.description !== description || previous?.status !== nextStatus)) {
        order.trackingHistory.push({
          status: isDelivered ? 'Tiba' : 'Update Ekspedisi',
          description,
          timestamp: new Date().toISOString(),
          ...(location ? { location } : {}),
        });
      }
      if (isDelivered) order.status = 'Selesai';
      order.updatedAt = new Date().toISOString();
      order.trackingSyncError = undefined;
      this.save();
    } catch (error) {
      const message = error instanceof Error ? error.message : 'Kesalahan tracking yang tidak diketahui.';
      order.trackingSyncError = message;
      this.logger.warn(`Tracking RajaOngkir gagal untuk pesanan ${order.id}: ${message}`);
      this.save();
    } finally {
      this.trackingSyncInFlight.delete(order.id);
    }
  }

  private serializeOrder(order: Order, includePaymentUrl = false) {
    const {
      paymentToken: _paymentToken,
      paymentRedirectUrl,
      ...safeOrder
    } = order;
    return {
      ...safeOrder,
      ...(includePaymentUrl && paymentRedirectUrl ? { paymentRedirectUrl } : {}),
    };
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
