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
import type { DecodedIdToken } from 'firebase-admin/auth';
import {
  createHash,
  randomBytes,
  scryptSync,
  timingSafeEqual,
} from 'node:crypto';
import {
  existsSync,
  mkdirSync,
  readFileSync,
  writeFileSync,
} from 'node:fs';
import { join } from 'node:path';

type Role = 'admin' | 'partner' | 'user';
type User = {
  id: string;
  name: string;
  email: string;
  passwordHash: string;
  role: Role;
  createdAt: string;
  firebaseUid?: string;
  username?: string;
  phoneNumber?: string;
  emailVerified?: boolean;
  active?: boolean;
  partnerStatus?: 'pending' | 'approved' | 'rejected';
  storeName?: string;
  storeDescription?: string;
  storePhone?: string;
  storeAddress?: string;
};
type Product = {
  id: string;
  title: string;
  subtitle: string;
  category: string;
  occasion: string;
  price: number;
  stock: number;
  tag: string;
  primaryImage: string;
  secondaryImage: string;
  createdAt: string;
  updatedAt: string;
  ownerId?: string;
  status?: 'active' | 'paused';
};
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
    ownerId?: string | null;
    fulfillmentStatus?: string;
    carrierCode?: string;
    carrierName?: string;
    resiNumber?: string;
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
type Activity = {
  id: string;
  actorId: string;
  actorRole: Role | 'system';
  action: string;
  target: string;
  createdAt: string;
};
type Report = {
  id: string;
  userId: string;
  subject: string;
  description: string;
  status: 'open' | 'resolved';
  createdAt: string;
  updatedAt: string;
};
type AppConfig = {
  platformName: string;
  supportEmail: string;
  maintenanceMode: boolean;
};
type Store = {
  users: User[];
  products: Product[];
  orders: Order[];
  categories: string[];
  activities: Activity[];
  reports: Report[];
  config: AppConfig;
};

@Injectable()
export class AppService {
  private readonly logger = new Logger(AppService.name);
  private readonly dataDir = join(process.cwd(), 'data');
  private readonly dataFile = join(this.dataDir, 'fitmatch.json');
  private readonly uploadsDir = join(process.cwd(), 'uploads');
  private store: Store;
  private sessions = new Map<string, { userId: string; role: Role }>();
  private trackingSyncInFlight = new Set<string>();

  constructor() {
    if (!existsSync(this.dataDir)) mkdirSync(this.dataDir, { recursive: true });
    this.store = this.loadStore();
    this.seed();
  }

  private loadStore(): Store {
    if (!existsSync(this.dataFile)) {
      return this.emptyStore();
    }

    try {
      const loaded = JSON.parse(readFileSync(this.dataFile, 'utf8')) as
        | Partial<Store>
        | null;
      if (
        !loaded ||
        !Array.isArray(loaded.users) ||
        !Array.isArray(loaded.products) ||
        !Array.isArray(loaded.orders)
      ) {
        throw new Error('Stored users, products, or orders are missing.');
      }
      return {
        ...loaded,
        users: loaded.users,
        products: loaded.products,
        orders: loaded.orders,
        categories: Array.isArray(loaded.categories) ? loaded.categories : [],
        activities: Array.isArray(loaded.activities) ? loaded.activities : [],
        reports: Array.isArray(loaded.reports) ? loaded.reports : [],
        config: {
          platformName: loaded.config?.platformName || 'FitMatch AI',
          supportEmail: loaded.config?.supportEmail || '',
          maintenanceMode: loaded.config?.maintenanceMode === true,
        },
      };
    } catch (error) {
      const detail = error instanceof Error ? error.message : String(error);
      throw new Error(
        `Unable to load existing FitMatch data from ${this.dataFile}: ${detail}`,
      );
    }
  }

  private emptyStore(): Store {
    return {
      users: [],
      products: [],
      orders: [],
      categories: [],
      activities: [],
      reports: [],
      config: {
        platformName: 'FitMatch AI',
        supportEmail: '',
        maintenanceMode: false,
      },
    };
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
  private defaultUsername(name: string) {
    return (
      name
        .trim()
        .split(/\s+/)
        .slice(0, 2)
        .join('_')
        .toLowerCase()
        .replace(/[^a-z0-9._]+/g, '_')
        .replace(/^_+|_+$/g, '')
        .slice(0, 30) || 'user'
    );
  }
  private safeUser(user: User) {
    return {
      id: user.id,
      name: user.name,
      username: user.username || this.defaultUsername(user.name),
      email: user.email,
      phoneNumber: user.phoneNumber || null,
      emailVerified: user.emailVerified ?? false,
      role: user.role,
      createdAt: user.createdAt,
      active: user.active !== false,
      ...(user.role === 'partner'
        ? {
            partnerStatus: user.partnerStatus || 'pending',
            store: {
              name: user.storeName || '',
              description: user.storeDescription || '',
              phone: user.storePhone || '',
              address: user.storeAddress || '',
            },
          }
        : {}),
    };
  }

  private seed() {
    const adminEmail = (process.env.ADMIN_SECRET_EMAIL || 'admin@fitmatch.ai').toLowerCase();
    if (!this.store.users.some(u => u.email === adminEmail)) {
      this.store.users.push({ id: this.id('USR'), name: 'Administrator', email: adminEmail, passwordHash: this.hashPassword(process.env.ADMIN_SECRET_PASSWORD || 'admin123'), role: 'admin', active: true, createdAt: new Date().toISOString() });
    }
    const demoEmail = 'demo@fitmatch.ai';
    if (!this.store.users.some(u => u.email === demoEmail)) {
      this.store.users.push({ id: this.id('USR'), name: 'Maula Adiba', email: demoEmail, passwordHash: this.hashPassword('password123'), role: 'user', active: true, createdAt: new Date().toISOString() });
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
  getProducts() {
    return {
      items: this.store.products.filter((product) =>
        this.isCatalogProductAvailable(product),
      ),
    };
  }
  getProduct(id: string) {
    const product = this.store.products.find(
      (candidate) => candidate.id === id && this.isCatalogProductAvailable(candidate),
    );
    if (!product) throw new NotFoundException('Produk tidak ditemukan.');
    return product;
  }

  register(name = '', email = '', password = '') {
    name = name.trim(); email = email.trim().toLowerCase();
    if (name.length < 3) throw new BadRequestException('Nama minimal 3 karakter.');
    if (!/^\S+@\S+\.\S+$/.test(email)) throw new BadRequestException('Format email tidak valid.');
    if (password.length < 6) throw new BadRequestException('Kata sandi minimal 6 karakter.');
    if (this.store.users.some(u => u.email === email)) throw new ConflictException('Email sudah terdaftar.');
    const user: User = { id: this.id('USR'), name, email, passwordHash: this.hashPassword(password), role: 'user', active: true, createdAt: new Date().toISOString() };
    this.store.users.push(user); this.save();
    return this.createSession(user);
  }

  registerPartner(
    name = '',
    email = '',
    password = '',
    storeName = '',
  ) {
    name = name.trim();
    email = email.trim().toLowerCase();
    storeName = storeName.trim();
    if (name.length < 3) throw new BadRequestException('Nama minimal 3 karakter.');
    if (!/^\S+@\S+\.\S+$/.test(email)) throw new BadRequestException('Format email tidak valid.');
    if (password.length < 8) throw new BadRequestException('Kata sandi minimal 8 karakter.');
    if (storeName.length < 3) throw new BadRequestException('Nama toko minimal 3 karakter.');
    if (this.store.users.some((user) => user.email === email)) {
      throw new ConflictException('Email sudah terdaftar.');
    }

    const user: User = {
      id: this.id('MIT'),
      name,
      email,
      passwordHash: this.hashPassword(password),
      role: 'partner',
      active: true,
      partnerStatus: 'pending',
      storeName,
      createdAt: new Date().toISOString(),
    };
    this.store.users.push(user);
    this.logActivity(user, 'partner.registration_submitted', user.id);
    this.save();
    return {
      ok: true,
      status: 'pending',
      message: 'Pendaftaran tersimpan dan menunggu persetujuan Developer.',
    };
  }

  login(email = '', password = '', expectedRole?: string) {
    email = email.trim().toLowerCase();
    const user = this.store.users.find(u => u.email === email);
    if (!user || !this.verifyPassword(password, user.passwordHash)) throw new UnauthorizedException('Email atau kata sandi salah.');
    if (user.active === false) {
      throw new UnauthorizedException('Akun ini dinonaktifkan oleh Developer.');
    }
    if (expectedRole && expectedRole !== user.role) {
      throw new UnauthorizedException(
        expectedRole === 'admin'
          ? 'Akun ini bukan akun Developer.'
          : expectedRole === 'partner'
            ? 'Akun ini bukan akun Mitra.'
            : 'Akun ini tidak memiliki akses User.',
      );
    }
    if (user.role === 'partner' && user.partnerStatus !== 'approved') {
      throw new UnauthorizedException(
        user.partnerStatus === 'rejected'
          ? 'Pendaftaran Mitra ditolak. Hubungi dukungan untuk informasi lebih lanjut.'
          : 'Akun Mitra masih menunggu persetujuan Developer.',
      );
    }
    return this.createSession(user);
  }

  loginWithGoogle(decodedToken: DecodedIdToken) {
    const firebaseInfo = decodedToken.firebase as
      | { sign_in_provider?: string }
      | undefined;
    if (
      firebaseInfo?.sign_in_provider !== 'google.com' ||
      decodedToken.email_verified !== true ||
      !decodedToken.uid ||
      !decodedToken.email
    ) {
      throw new UnauthorizedException(
        'Akun Google harus memiliki email terverifikasi.',
      );
    }

    const email = decodedToken.email.trim().toLowerCase();
    const firebaseUid = decodedToken.uid;
    let user = this.store.users.find(
      (candidate) => candidate.firebaseUid === firebaseUid,
    );
    if (user?.role === 'admin') {
      throw new UnauthorizedException(
        'Login Google tidak tersedia untuk akun Admin.',
      );
    }

    if (!user) {
      user = this.store.users.find((candidate) => candidate.email === email);
      if (user?.role === 'admin') {
        throw new UnauthorizedException(
          'Login Google tidak tersedia untuk akun Admin.',
        );
      }
      if (user?.firebaseUid && user.firebaseUid !== firebaseUid) {
        throw new UnauthorizedException(
          'Email ini sudah terhubung ke akun Google lain.',
        );
      }
    }

    if (!user) {
      user = {
        id: this.id('USR'),
        name: decodedToken.name?.trim() || email.split('@')[0],
        email,
        passwordHash: this.hashPassword(randomBytes(32).toString('hex')),
        role: 'user',
        createdAt: new Date().toISOString(),
        firebaseUid,
      };
      this.store.users.push(user);
    } else {
      const linkedUser = user;
      const emailOwner = this.store.users.find(
        (candidate) =>
          candidate.id !== linkedUser.id && candidate.email === email,
      );
      if (emailOwner) {
        throw new ConflictException(
          'Email Google tersebut sudah digunakan akun lain.',
        );
      }
      user.email = email;
      user.firebaseUid = firebaseUid;
    }

    user.emailVerified = true;
    if (typeof decodedToken.phone_number === 'string') {
      user.phoneNumber = decodedToken.phone_number;
    }
    this.save();
    return this.createSession(user);
  }

  syncFirebaseProfile(user: User, decodedToken: DecodedIdToken) {
    const firebaseInfo = decodedToken.firebase as
      | { sign_in_provider?: string }
      | undefined;
    if (
      user.role !== 'user' ||
      !user.firebaseUid ||
      user.firebaseUid !== decodedToken.uid ||
      firebaseInfo?.sign_in_provider !== 'google.com' ||
      decodedToken.email_verified !== true ||
      !decodedToken.email
    ) {
      throw new UnauthorizedException(
        'Token Firebase tidak cocok dengan akun yang sedang digunakan.',
      );
    }

    const email = decodedToken.email.trim().toLowerCase();
    const emailOwner = this.store.users.find(
      (candidate) => candidate.id !== user.id && candidate.email === email,
    );
    if (emailOwner) {
      throw new ConflictException(
        'Email Google tersebut sudah digunakan akun lain.',
      );
    }

    user.email = email;
    user.emailVerified = true;
    if (typeof decodedToken.phone_number === 'string') {
      user.phoneNumber = decodedToken.phone_number;
    }
    this.save();
    return this.safeUser(user);
  }

  updateProfile(user: User, body: { username?: string }) {
    const username = String(body?.username || '').trim().toLowerCase();
    if (!/^[a-z0-9][a-z0-9._]{2,29}$/.test(username)) {
      throw new BadRequestException(
        'Username harus 3–30 karakter dan hanya boleh berisi huruf, angka, titik, atau garis bawah.',
      );
    }

    const taken = this.store.users.some(
      (candidate) =>
        candidate.id !== user.id &&
        (candidate.username || this.defaultUsername(candidate.name)) ===
          username,
    );
    if (taken) throw new ConflictException('Username sudah digunakan.');

    user.username = username;
    this.save();
    return this.safeUser(user);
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
    const user = this.store.users.find(u => u.id === session.userId);
    if (!user) throw new UnauthorizedException('Akun tidak ditemukan.');
    if (user.active === false) {
      this.sessions.delete(token);
      throw new UnauthorizedException('Akun ini dinonaktifkan oleh Developer.');
    }
    if (session.role !== user.role) {
      this.sessions.delete(token);
      throw new UnauthorizedException('Hak akses akun telah berubah. Silakan login kembali.');
    }
    if (requiredRole && user.role !== requiredRole) {
      throw new UnauthorizedException(
        requiredRole === 'admin'
          ? 'Akses hanya untuk Developer.'
          : requiredRole === 'partner'
            ? 'Akses hanya untuk Mitra yang telah disetujui.'
            : 'Akses hanya untuk User.',
      );
    }
    if (user.role === 'partner' && user.partnerStatus !== 'approved') {
      this.sessions.delete(token);
      throw new UnauthorizedException('Akun Mitra belum disetujui atau sudah tidak aktif.');
    }
    return user;
  }
  logout(authorization?: string) { const token = authorization?.startsWith('Bearer ') ? authorization.slice(7) : ''; this.sessions.delete(token); return { ok: true, message: 'Berhasil keluar.' }; }
  getProfile(user: User) { return this.safeUser(user); }

  getAdminDashboard() {
    const paidOrders = this.store.orders.filter(
      (order) => order.paymentStatus === 'Dibayar',
    );
    return {
      users: this.store.users.filter((user) => user.role === 'user').length,
      partners: this.store.users.filter((user) => user.role === 'partner').length,
      pendingPartners: this.store.users.filter(
        (user) => user.role === 'partner' && user.partnerStatus === 'pending',
      ).length,
      products: this.store.products.length,
      orders: this.store.orders.length,
      revenue: paidOrders.reduce((sum, order) => sum + order.total, 0),
      openReports: this.store.reports.filter((report) => report.status === 'open').length,
      recentActivity: this.store.activities.slice(0, 10),
    };
  }

  getAdminUsers() {
    return {
      items: this.store.users
        .filter((user) => user.role === 'user' || user.role === 'partner')
        .map((user) => this.safeUser(user)),
    };
  }

  setUserActive(id: string, active: boolean | undefined, actor: User) {
    if (typeof active !== 'boolean') {
      throw new BadRequestException('Nilai active harus boolean.');
    }
    const user = this.store.users.find((candidate) => candidate.id === id);
    if (!user || (user.role !== 'user' && user.role !== 'partner')) {
      throw new NotFoundException('Akun User atau Mitra tidak ditemukan.');
    }
    user.active = active;
    if (user.role === 'partner' && !active) {
      for (const product of this.store.products) {
        if (product.ownerId === user.id) {
          product.status = 'paused';
          product.updatedAt = new Date().toISOString();
        }
      }
    }
    this.logActivity(actor, active ? 'account.enabled' : 'account.disabled', id);
    this.save();
    return this.safeUser(user);
  }

  getAdminPartners(status?: string) {
    const allowed = ['pending', 'approved', 'rejected'];
    if (status && !allowed.includes(status)) {
      throw new BadRequestException('Filter status pendaftaran Mitra tidak valid.');
    }
    return {
      items: this.store.users
        .filter(
          (user) =>
            user.role === 'partner' &&
            (!status || (user.partnerStatus || 'pending') === status),
        )
        .map((user) => this.safeUser(user)),
    };
  }

  setPartnerStatus(id: string, status: string, actor: User) {
    if (status !== 'approved' && status !== 'rejected') {
      throw new BadRequestException('Status Mitra harus approved atau rejected.');
    }
    const user = this.store.users.find(
      (candidate) => candidate.id === id && candidate.role === 'partner',
    );
    if (!user) throw new NotFoundException('Pendaftaran Mitra tidak ditemukan.');
    user.partnerStatus = status;
    if (status === 'rejected') {
      for (const product of this.store.products) {
        if (product.ownerId === user.id) {
          product.status = 'paused';
          product.updatedAt = new Date().toISOString();
        }
      }
    }
    this.logActivity(actor, `partner.${status}`, id);
    this.save();
    return this.safeUser(user);
  }

  getAdminCategories() {
    return {
      items: [...new Set([
        ...this.store.categories,
        ...this.store.products.map((product) => product.category),
      ])].sort((a, b) => a.localeCompare(b)),
    };
  }

  addAdminCategory(name: string, actor: User) {
    const category = String(name || '').trim();
    if (category.length < 2 || category.length > 50) {
      throw new BadRequestException('Nama kategori harus berisi 2–50 karakter.');
    }
    const existing = this.getAdminCategories().items;
    if (existing.some((value) => value.toLowerCase() === category.toLowerCase())) {
      throw new ConflictException('Kategori sudah tersedia.');
    }
    this.store.categories.push(category);
    this.logActivity(actor, 'category.created', category);
    this.save();
    return { name: category };
  }

  deleteAdminCategory(name: string, actor: User) {
    const category = this.store.categories.find(
      (value) => value.toLowerCase() === name.toLowerCase(),
    );
    if (!category) throw new NotFoundException('Kategori tidak ditemukan.');
    if (this.store.products.some((product) => product.category === category)) {
      throw new BadRequestException('Kategori masih digunakan oleh produk.');
    }
    this.store.categories = this.store.categories.filter(
      (value) => value !== category,
    );
    this.logActivity(actor, 'category.deleted', category);
    this.save();
    return { ok: true };
  }

  getAdminActivities() {
    return { items: this.store.activities.slice(0, 200) };
  }

  getAdminReports() {
    return {
      items: this.store.reports.map((report) => ({
        ...report,
        userName:
          this.store.users.find((user) => user.id === report.userId)?.name ||
          'Akun dihapus',
      })),
    };
  }

  createReport(user: User, body: { subject?: string; description?: string }) {
    const subject = String(body?.subject || '').trim();
    const description = String(body?.description || '').trim();
    if (subject.length < 3 || subject.length > 100) {
      throw new BadRequestException('Judul laporan harus berisi 3–100 karakter.');
    }
    if (description.length < 10 || description.length > 3000) {
      throw new BadRequestException('Detail laporan harus berisi 10–3000 karakter.');
    }
    const now = new Date().toISOString();
    const report: Report = {
      id: this.id('RPT'),
      userId: user.id,
      subject,
      description,
      status: 'open',
      createdAt: now,
      updatedAt: now,
    };
    this.store.reports.unshift(report);
    this.logActivity(user, 'report.created', report.id);
    this.save();
    return report;
  }

  setReportStatus(id: string, status: string, actor: User) {
    if (status !== 'open' && status !== 'resolved') {
      throw new BadRequestException('Status laporan harus open atau resolved.');
    }
    const report = this.store.reports.find((candidate) => candidate.id === id);
    if (!report) throw new NotFoundException('Laporan tidak ditemukan.');
    report.status = status;
    report.updatedAt = new Date().toISOString();
    this.logActivity(actor, `report.${status}`, id);
    this.save();
    return report;
  }

  getAdminConfig() {
    return this.store.config;
  }

  updateAdminConfig(
    body: Partial<AppConfig>,
    actor: User,
  ) {
    const platformName = String(body.platformName ?? this.store.config.platformName).trim();
    const supportEmail = String(body.supportEmail ?? this.store.config.supportEmail).trim();
    const maintenanceMode = body.maintenanceMode ?? this.store.config.maintenanceMode;
    if (platformName.length < 2 || platformName.length > 80) {
      throw new BadRequestException('Nama aplikasi harus berisi 2–80 karakter.');
    }
    if (
      supportEmail &&
      !/^\S+@\S+\.\S+$/.test(supportEmail)
    ) {
      throw new BadRequestException('Format email dukungan tidak valid.');
    }
    if (typeof maintenanceMode !== 'boolean') {
      throw new BadRequestException('maintenanceMode harus boolean.');
    }
    this.store.config = { platformName, supportEmail, maintenanceMode };
    this.logActivity(actor, 'configuration.updated', 'platform');
    this.save();
    return this.store.config;
  }

  private logActivity(actor: User, action: string, target: string) {
    this.store.activities.unshift({
      id: this.id('ACT'),
      actorId: actor.id,
      actorRole: actor.role,
      action,
      target,
      createdAt: new Date().toISOString(),
    });
    this.store.activities = this.store.activities.slice(0, 500);
  }

  createProduct(body: Partial<Product>) {
    const product = this.validateProduct(body);
    const now = new Date().toISOString();
    const saved: Product = { ...product, id: this.id('PRD'), status: 'active', createdAt: now, updatedAt: now };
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

  getAdminProducts() {
    return {
      items: this.store.products.map((product) => ({
        ...product,
        status: product.status || 'active',
        ownerName: this.store.users.find((user) => user.id === product.ownerId)?.storeName || 'FitMatch AI',
      })),
    };
  }

  setProductStatus(id: string, status: string, actor: User) {
    if (status !== 'active' && status !== 'paused') {
      throw new BadRequestException('Status produk harus active atau paused.');
    }
    const product = this.store.products.find((candidate) => candidate.id === id);
    if (!product) throw new NotFoundException('Produk tidak ditemukan.');
    product.status = status;
    product.updatedAt = new Date().toISOString();
    this.logActivity(actor, `product.${status}`, product.id);
    this.save();
    return product;
  }

  getPartnerProfile(user: User) {
    return this.safeUser(user);
  }

  updatePartnerProfile(
    user: User,
    body: {
      storeName?: string;
      storeDescription?: string;
      storePhone?: string;
      storeAddress?: string;
    },
  ) {
    const storeName = String(body.storeName ?? user.storeName ?? '').trim();
    const storeDescription = String(body.storeDescription ?? user.storeDescription ?? '').trim();
    const storePhone = String(body.storePhone ?? user.storePhone ?? '').trim();
    const storeAddress = String(body.storeAddress ?? user.storeAddress ?? '').trim();
    if (storeName.length < 3 || storeName.length > 100) {
      throw new BadRequestException('Nama toko harus berisi 3–100 karakter.');
    }
    if (storeDescription.length > 1000 || storePhone.length > 40 || storeAddress.length > 300) {
      throw new BadRequestException('Informasi toko melebihi batas panjang yang diizinkan.');
    }
    user.storeName = storeName;
    user.storeDescription = storeDescription;
    user.storePhone = storePhone;
    user.storeAddress = storeAddress;
    this.logActivity(user, 'partner.profile_updated', user.id);
    this.save();
    return this.safeUser(user);
  }

  getPartnerProducts(user: User) {
    return {
      items: this.store.products.filter((product) => product.ownerId === user.id),
    };
  }

  createPartnerProduct(user: User, body: Partial<Product>) {
    const product = this.validateProduct(body);
    if (!this.isProductImageReference(product.primaryImage)) {
      throw new BadRequestException('Unggah foto produk utama sebelum menyimpan.');
    }
    const secondaryImage = product.secondaryImage || product.primaryImage;
    if (!this.isProductImageReference(secondaryImage)) {
      throw new BadRequestException('Foto produk kedua tidak valid.');
    }
    const now = new Date().toISOString();
    const saved: Product = {
      ...product,
      secondaryImage,
      tag: product.tag || 'Mitra',
      id: this.id('PRD'),
      ownerId: user.id,
      status: 'active',
      createdAt: now,
      updatedAt: now,
    };
    this.store.products.unshift(saved);
    this.logActivity(user, 'product.created', saved.id);
    this.save();
    return saved;
  }

  updatePartnerProduct(user: User, id: string, body: Partial<Product>) {
    const index = this.store.products.findIndex(
      (product) => product.id === id && product.ownerId === user.id,
    );
    if (index < 0) throw new NotFoundException('Produk Mitra tidak ditemukan.');
    const old = this.store.products[index];
    const updated = this.validateProduct({ ...old, ...body });
    if (
      !this.isProductImageReference(updated.primaryImage) ||
      !this.isProductImageReference(updated.secondaryImage)
    ) {
      throw new BadRequestException('Foto produk tidak valid.');
    }
    this.store.products[index] = {
      ...old,
      ...updated,
      id,
      ownerId: user.id,
      status: old.status || 'active',
      createdAt: old.createdAt,
      updatedAt: new Date().toISOString(),
    };
    this.logActivity(user, 'product.updated', id);
    this.save();
    return this.store.products[index];
  }

  deletePartnerProduct(user: User, id: string) {
    const index = this.store.products.findIndex(
      (product) => product.id === id && product.ownerId === user.id,
    );
    if (index < 0) throw new NotFoundException('Produk Mitra tidak ditemukan.');
    this.store.products.splice(index, 1);
    this.logActivity(user, 'product.deleted', id);
    this.save();
    return { ok: true, message: 'Produk berhasil dihapus.' };
  }

  uploadProductImage(dataUrl: string) {
    const match = /^data:image\/(jpeg|png|webp);base64,([A-Za-z0-9+/]+={0,2})$/.exec(
      dataUrl,
    );
    if (!match) {
      throw new BadRequestException('Foto harus berformat JPEG, PNG, atau WebP.');
    }
    const image = Buffer.from(match[2], 'base64');
    const hasValidSignature =
      match[1] === 'jpeg'
        ? image[0] === 0xff && image[1] === 0xd8 && image[2] === 0xff
        : match[1] === 'png'
          ? image.subarray(0, 8).equals(
              Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
            )
          : image.toString('ascii', 0, 4) === 'RIFF' &&
            image.toString('ascii', 8, 12) === 'WEBP';
    if (
      image.length === 0 ||
      image.length > 5 * 1024 * 1024 ||
      image.toString('base64') !== match[2] ||
      !hasValidSignature
    ) {
      throw new BadRequestException('Ukuran foto maksimal 5 MB atau data foto tidak valid.');
    }
    if (!existsSync(this.uploadsDir)) {
      mkdirSync(this.uploadsDir, { recursive: true });
    }
    const extension = match[1] === 'jpeg' ? 'jpg' : match[1];
    const filename = `img-${randomBytes(16).toString('hex')}.${extension}`;
    writeFileSync(join(this.uploadsDir, filename), image, { flag: 'wx' });
    return { url: `/api/media/${filename}` };
  }

  getProductImage(filename: string) {
    if (!/^img-[a-f0-9]{32}\.(jpg|png|webp)$/.test(filename)) {
      throw new NotFoundException('Foto tidak ditemukan.');
    }
    const imagePath = join(this.uploadsDir, filename);
    if (!existsSync(imagePath)) throw new NotFoundException('Foto tidak ditemukan.');
    const contentType = filename.endsWith('.jpg')
      ? 'image/jpeg'
      : filename.endsWith('.png')
        ? 'image/png'
        : 'image/webp';
    return {
      data: readFileSync(imagePath),
      contentType,
    };
  }

  private isProductImageReference(value: string) {
    return (
      value.startsWith('https://') ||
      /^\/api\/media\/img-[a-f0-9]{32}\.(jpg|png|webp)$/.test(value)
    );
  }

  private isCatalogProductAvailable(product: Product) {
    if (product.status === 'paused') return false;
    if (!product.ownerId) return true;
    const owner = this.store.users.find((user) => user.id === product.ownerId);
    return (
      owner?.role === 'partner' &&
      owner.active !== false &&
      owner.partnerStatus === 'approved'
    );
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
      const product = this.store.products.find(
        (candidate) =>
          candidate.id === line.itemId && candidate.status !== 'paused',
      );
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
      ownerId: product.ownerId || null,
      fulfillmentStatus: 'Menunggu Pembayaran',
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

  getPartnerOrders(user: User) {
    const orders = this.store.orders.flatMap((order) => {
      const partnerItems = order.items.filter((item) => item.ownerId === user.id);
      if (partnerItems.length === 0) return [];
      const customer = this.store.users.find(
        (candidate) => candidate.id === order.userId,
      );
      return [{
        ...this.serializeOrder({
          ...order,
          items: partnerItems,
          total: partnerItems.reduce(
            (total, item) => total + item.price * item.quantity,
            0,
          ),
        }),
        customer: customer ? { id: customer.id, name: customer.name } : null,
      }];
    });
    return { items: orders };
  }

  updatePartnerOrderItem(
    user: User,
    orderId: string,
    itemId: string,
    body: {
      status?: string;
      carrierCode?: string;
      resiNumber?: string;
    },
  ) {
    const order = this.store.orders.find((candidate) => candidate.id === orderId);
    if (!order) throw new NotFoundException('Pesanan tidak ditemukan.');
    const item = order.items.find(
      (candidate) =>
        candidate.itemId === itemId && candidate.ownerId === user.id,
    );
    if (!item) throw new NotFoundException('Produk pesanan Mitra tidak ditemukan.');
    if (order.paymentStatus !== 'Dibayar') {
      throw new BadRequestException('Pesanan hanya dapat diproses setelah pembayaran terverifikasi.');
    }

    const status = String(body.status || '');
    const currentStatus = item.fulfillmentStatus || 'Dibayar';
    const now = new Date().toISOString();
    if (status === 'Dikemas' && currentStatus === 'Dibayar') {
      item.fulfillmentStatus = status;
      order.trackingHistory.push({
        status,
        description: `${user.storeName || 'Mitra'} mulai menyiapkan ${item.title}.`,
        timestamp: now,
        location: user.storeName || 'Mitra FitMatch',
      });
    } else if (status === 'Dikirim' && currentStatus === 'Dikemas') {
      const carrierCode = String(body.carrierCode || '').trim().toLowerCase();
      const resiNumber = String(body.resiNumber || '').trim();
      if (!/^[a-z0-9-]{2,20}$/.test(carrierCode)) {
        throw new BadRequestException('Kode kurir tidak valid.');
      }
      if (resiNumber.length < 5 || resiNumber.length > 50) {
        throw new BadRequestException('Nomor resi harus berisi 5–50 karakter.');
      }
      item.fulfillmentStatus = status;
      item.carrierCode = carrierCode;
      item.carrierName = this.carrierName(carrierCode);
      item.resiNumber = resiNumber;
      order.trackingHistory.push({
        status,
        description: `${item.title} diserahkan kepada ${item.carrierName}.`,
        timestamp: now,
        location: user.storeName || item.carrierName,
      });
    } else {
      throw new BadRequestException(
        'Status produk hanya dapat berubah dari Dibayar ke Dikemas, lalu ke Dikirim.',
      );
    }

    const itemStatuses = order.items.map(
      (orderItem) => orderItem.fulfillmentStatus || 'Dibayar',
    );
    if (itemStatuses.every((itemStatus) => itemStatus === itemStatuses[0])) {
      order.status = itemStatuses[0];
      if (order.status === 'Dikirim') {
        const shipmentItems = order.items.filter((orderItem) => orderItem.resiNumber);
        if (shipmentItems.length === 1) {
          order.carrierCode = shipmentItems[0].carrierCode;
          order.carrierName = shipmentItems[0].carrierName;
          order.resiNumber = shipmentItems[0].resiNumber || '';
        } else {
          order.carrierCode = undefined;
          order.carrierName = 'Beberapa ekspedisi';
          order.resiNumber = '';
        }
      }
    }
    order.updatedAt = now;
    this.logActivity(user, `order.item.${status.toLowerCase()}`, `${orderId}:${itemId}`);
    this.save();
    return this.serializeOrder(order);
  }

  getPartnerSales(user: User) {
    const lines = this.store.orders.flatMap((order) =>
      order.items
        .filter((item) => item.ownerId === user.id)
        .map((item) => ({
          orderId: order.id,
          title: item.title,
          quantity: item.quantity,
          unitPrice: item.price,
          status: item.fulfillmentStatus || order.status,
          paymentStatus: order.paymentStatus,
          createdAt: order.createdAt,
          total: item.price * item.quantity,
        })),
    );
    const paidLines = lines.filter((line) => line.paymentStatus === 'Dibayar');
    return {
      totalOrders: new Set(lines.map((line) => line.orderId)).size,
      paidOrders: new Set(paidLines.map((line) => line.orderId)).size,
      grossSales: paidLines.reduce((sum, line) => sum + line.total, 0),
      items: lines,
    };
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

  updateOrderStatus(id: string, status: string, actor?: User) {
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
    if (
      status === 'Dibatalkan' &&
      order.items.some(
        (item) =>
          item.fulfillmentStatus === 'Dikirim' ||
          item.fulfillmentStatus === 'Selesai',
      )
    ) {
      throw new BadRequestException(
        'Pesanan tidak dapat dibatalkan setelah salah satu produk dikirim.',
      );
    }
    order.status = status;
    for (const item of order.items) item.fulfillmentStatus = status;
    order.updatedAt = new Date().toISOString();
    order.trackingHistory.push({
      status,
      description: status === 'Dikemas'
        ? 'Pesanan sedang disiapkan dan dikemas oleh penjual.'
        : 'Pesanan dibatalkan oleh Admin.',
      timestamp: order.updatedAt,
      location: 'Pusat pemrosesan FitMatch',
    });
    if (actor) this.logActivity(actor, `order.${status.toLowerCase()}`, id);
    this.save();
    return this.serializeOrder(order);
  }

  updateOrderShipment(
    id: string,
    body: { carrierCode?: string; resiNumber?: string },
    actor?: User,
  ) {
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
    for (const item of order.items) {
      item.fulfillmentStatus = 'Dikirim';
      item.carrierCode = carrierCode;
      item.carrierName = order.carrierName;
      item.resiNumber = resiNumber;
    }
    order.updatedAt = new Date().toISOString();
    order.lastTrackingSyncAt = undefined;
    order.trackingSyncError = undefined;
    order.trackingHistory.push({
      status: 'Dikirim',
      description: 'Paket telah diserahkan kepada ekspedisi.',
      timestamp: order.updatedAt,
      location: order.carrierName,
    });
    if (actor) this.logActivity(actor, 'order.dikirim', id);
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
    for (const item of order.items) {
      if (item.fulfillmentStatus === 'Menunggu Pembayaran') {
        item.fulfillmentStatus = paymentStatus;
      }
    }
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
    this.store.activities.unshift({
      id: this.id('ACT'),
      actorId: 'midtrans',
      actorRole: 'system',
      action: `payment.${paymentStatus.toLowerCase().replace(/\s+/g, '_')}`,
      target: order.id,
      createdAt: order.updatedAt,
    });
    this.store.activities = this.store.activities.slice(0, 500);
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
      if (isDelivered) {
        order.status = 'Selesai';
        for (const item of order.items) item.fulfillmentStatus = 'Selesai';
      }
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

  private localFashionReply(
    message: string,
    wardrobeItems: string[],
    hasImage: boolean,
  ) {
    const text = message.toLowerCase();
    const wardrobeHint = wardrobeItems.length
      ? ` Kamu bisa mulai dari koleksi lemari: ${wardrobeItems.slice(0, 3).join(', ')}.`
      : '';
    const setupNotice =
      ' Mode bantuan lokal aktif karena AI_API_KEY belum dikonfigurasi.';

    if (hasImage) {
      return {
        answer:
          'Aku belum bisa menganalisis detail foto sebelum AI_API_KEY dikonfigurasi. ' +
          'Sambil itu, ceritakan warna atau jenis pakaian di foto agar aku bisa bantu memberi saran styling.' +
          setupNotice,
        source: 'local',
      };
    }

    let suggestion: string;
    if (text.includes('kuliah')) {
      suggestion =
        'Untuk kuliah, padukan atasan yang nyaman dengan celana straight-cut warna netral dan sneakers agar rapi tetapi tetap santai.';
    } else if (
      text.includes('kerja') ||
      text.includes('kantor') ||
      text.includes('formal')
    ) {
      suggestion =
        'Untuk kerja atau acara formal, pilih kemeja atau blouse sederhana, bawahan bahan warna netral, dan loafers.';
    } else if (
      text.includes('nongkrong') ||
      text.includes('jalan') ||
      text.includes('santai')
    ) {
      suggestion =
        'Untuk jalan santai, coba kaus atau atasan kasual dengan outer ringan, bawahan yang nyaman, dan sneakers.';
    } else {
      suggestion =
        'Aku bisa bantu pilih outfit untuk kuliah, kerja, acara formal, atau jalan santai. Kamu mau berpakaian untuk aktivitas apa?';
    }

    return {
      answer: `${suggestion}${wardrobeHint}${setupNotice}`,
      source: 'local',
    };
  }

async chatWithAi(body: {
  message?: string;
  wardrobeItems?: string[];
  catalogItems?: string[];
  imageBase64?: string;
  imageMimeType?: string;
} = {}) {
  const apiUrl =
    process.env.AI_API_URL ||
    'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';
  const apiKey = process.env.AI_API_KEY?.trim();
  const message = String(body.message || 'Bantu analisis pakaian ini.');
  const wardrobeItems = body.wardrobeItems || [];

  if (!apiKey || apiKey.includes('MASUKKAN_API_KEY')) {
    return this.localFashionReply(message, wardrobeItems, Boolean(body.imageBase64));
  }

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

  let response: Response;
  try {
    response = await fetch(`${apiUrl}?key=${apiKey}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        contents: [{ parts }],
        generationConfig: { temperature: 0.7 },
      }),
      signal: AbortSignal.timeout(30000),
    });
  } catch (error) {
    const detail = error instanceof Error ? error.message : String(error);
    this.logger.warn(`Gemini chat request failed: ${detail}`);
    throw new BadGatewayException(
      'Layanan AI sedang tidak dapat dijangkau. Coba lagi beberapa saat.',
    );
  }

  let data: any;
  try {
    data = await response.json();
  } catch {
    this.logger.warn(`Gemini chat returned invalid JSON (${response.status}).`);
    throw new BadGatewayException(
      'Layanan AI mengirim respons yang tidak valid. Coba lagi nanti.',
    );
  }

  if (!response.ok) {
    this.logger.warn(
      `Gemini chat request rejected (${response.status}): ${data?.error?.message || 'unknown error'}`,
    );
    throw new BadGatewayException(
      'Layanan AI menolak permintaan. Periksa API key dan konfigurasi Gemini.',
    );
  }

  const answer = data?.candidates?.[0]?.content?.parts
    ?.map((part: any) => part.text || '')
    .join('\n')
    .trim();

  if (!answer) {
    this.logger.warn('Gemini chat returned no answer.');
    throw new BadGatewayException('Layanan AI belum memberikan jawaban.');
  }

  return { answer, source: 'gemini' };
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
