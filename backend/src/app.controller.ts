import {
  Body,
  BadRequestException,
  Controller,
  Delete,
  Get,
  Headers,
  Param,
  Patch,
  Post,
  Query,
  StreamableFile,
} from '@nestjs/common';
import { AppService } from './app.service';
import { FirebaseAdminService } from './firebase-admin.service';

@Controller()
export class AppController {
  constructor(
    private readonly service: AppService,
    private readonly firebaseAdmin: FirebaseAdminService,
  ) {}

  @Get('health')
  health() {
    return this.service.getHealth();
  }

  @Get('products')
  products() {
    return this.service.getProducts();
  }

  @Get('products/:id')
  product(@Param('id') id: string) {
    return this.service.getProduct(id);
  }

  @Get('media/:filename')
  productImage(@Param('filename') filename: string) {
    const image = this.service.getProductImage(filename);
    return new StreamableFile(image.data, {
      type: image.contentType,
      disposition: 'inline',
    });
  }

  @Post('auth/register')
  register(@Body() b: { name?: string; email?: string; password?: string }) {
    return this.service.register(b?.name, b?.email, b?.password);
  }

  @Post('auth/partner/register')
  registerPartner(
    @Body()
    b: {
      name?: string;
      email?: string;
      password?: string;
      storeName?: string;
    },
  ) {
    return this.service.registerPartner(
      b?.name,
      b?.email,
      b?.password,
      b?.storeName,
    );
  }

  @Post('auth/login')
  login(@Body() b: { email?: string; password?: string; role?: string }) {
    return this.service.login(b?.email, b?.password, b?.role);
  }

  @Post('auth/firebase/google')
  async loginWithGoogle(@Body() body: { idToken?: string }) {
    const idToken =
      typeof body?.idToken === 'string' ? body.idToken.trim() : '';
    if (!idToken) throw new BadRequestException('Firebase ID token wajib diisi.');
    const decodedToken = await this.firebaseAdmin.verifyIdToken(idToken);
    return this.service.loginWithGoogle(decodedToken);
  }

  @Patch('auth/firebase/profile')
  async syncFirebaseProfile(
    @Headers('authorization') auth: string,
    @Body() body: { idToken?: string },
  ) {
    const user = this.service.authenticate(auth, 'user');
    const idToken =
      typeof body?.idToken === 'string' ? body.idToken.trim() : '';
    if (!idToken) throw new BadRequestException('Firebase ID token wajib diisi.');
    const decodedToken = await this.firebaseAdmin.verifyIdToken(idToken);
    return this.service.syncFirebaseProfile(user, decodedToken);
  }

  @Post('auth/logout')
  logout(@Headers('authorization') auth?: string) {
    return this.service.logout(auth);
  }

  @Get('auth/me')
  me(@Headers('authorization') auth?: string) {
    return this.service.getProfile(this.service.authenticate(auth));
  }

  @Get('partner/profile')
  partnerProfile(@Headers('authorization') auth: string) {
    return this.service.getPartnerProfile(
      this.service.authenticate(auth, 'partner'),
    );
  }

  @Patch('partner/profile')
  updatePartnerProfile(
    @Headers('authorization') auth: string,
    @Body()
    body: {
      storeName?: string;
      storeDescription?: string;
      storePhone?: string;
      storeAddress?: string;
    },
  ) {
    return this.service.updatePartnerProfile(
      this.service.authenticate(auth, 'partner'),
      body,
    );
  }

  @Get('partner/products')
  partnerProducts(@Headers('authorization') auth: string) {
    return this.service.getPartnerProducts(
      this.service.authenticate(auth, 'partner'),
    );
  }

  @Post('partner/products')
  createPartnerProduct(
    @Headers('authorization') auth: string,
    @Body() body: any,
  ) {
    return this.service.createPartnerProduct(
      this.service.authenticate(auth, 'partner'),
      body,
    );
  }

  @Patch('partner/products/:id')
  updatePartnerProduct(
    @Headers('authorization') auth: string,
    @Param('id') id: string,
    @Body() body: any,
  ) {
    return this.service.updatePartnerProduct(
      this.service.authenticate(auth, 'partner'),
      id,
      body,
    );
  }

  @Delete('partner/products/:id')
  deletePartnerProduct(
    @Headers('authorization') auth: string,
    @Param('id') id: string,
  ) {
    return this.service.deletePartnerProduct(
      this.service.authenticate(auth, 'partner'),
      id,
    );
  }

  @Post('partner/media')
  uploadPartnerMedia(
    @Headers('authorization') auth: string,
    @Body() body: { dataUrl?: string },
  ) {
    this.service.authenticate(auth, 'partner');
    return this.service.uploadProductImage(String(body?.dataUrl || ''));
  }

  @Get('partner/orders')
  partnerOrders(@Headers('authorization') auth: string) {
    return this.service.getPartnerOrders(
      this.service.authenticate(auth, 'partner'),
    );
  }

  @Patch('partner/orders/:id/items/:itemId/status')
  updatePartnerOrderItem(
    @Headers('authorization') auth: string,
    @Param('id') id: string,
    @Param('itemId') itemId: string,
    @Body()
    body: {
      status?: string;
      carrierCode?: string;
      resiNumber?: string;
    },
  ) {
    return this.service.updatePartnerOrderItem(
      this.service.authenticate(auth, 'partner'),
      id,
      itemId,
      body,
    );
  }

  @Get('partner/sales')
  partnerSales(@Headers('authorization') auth: string) {
    return this.service.getPartnerSales(
      this.service.authenticate(auth, 'partner'),
    );
  }

  @Get('admin/dashboard')
  adminDashboard(@Headers('authorization') auth: string) {
    this.service.authenticate(auth, 'admin');
    return this.service.getAdminDashboard();
  }

  @Get('admin/users')
  adminUsers(@Headers('authorization') auth: string) {
    this.service.authenticate(auth, 'admin');
    return this.service.getAdminUsers();
  }

  @Patch('admin/users/:id/status')
  updateUserStatus(
    @Headers('authorization') auth: string,
    @Param('id') id: string,
    @Body() body: { active?: boolean },
  ) {
    const actor = this.service.authenticate(auth, 'admin');
    return this.service.setUserActive(id, body?.active, actor);
  }

  @Get('admin/partners')
  adminPartners(
    @Headers('authorization') auth: string,
    @Query('status') status?: string,
  ) {
    this.service.authenticate(auth, 'admin');
    return this.service.getAdminPartners(status);
  }

  @Patch('admin/partners/:id/status')
  updatePartnerStatus(
    @Headers('authorization') auth: string,
    @Param('id') id: string,
    @Body() body: { status?: string },
  ) {
    const actor = this.service.authenticate(auth, 'admin');
    return this.service.setPartnerStatus(id, String(body?.status || ''), actor);
  }

  @Get('admin/products')
  adminProducts(@Headers('authorization') auth: string) {
    this.service.authenticate(auth, 'admin');
    return this.service.getAdminProducts();
  }

  @Patch('admin/products/:id/status')
  updateProductStatus(
    @Headers('authorization') auth: string,
    @Param('id') id: string,
    @Body() body: { status?: string },
  ) {
    const actor = this.service.authenticate(auth, 'admin');
    return this.service.setProductStatus(id, String(body?.status || ''), actor);
  }

  @Get('admin/categories')
  adminCategories(@Headers('authorization') auth: string) {
    this.service.authenticate(auth, 'admin');
    return this.service.getAdminCategories();
  }

  @Post('admin/categories')
  createCategory(
    @Headers('authorization') auth: string,
    @Body() body: { name?: string },
  ) {
    const actor = this.service.authenticate(auth, 'admin');
    return this.service.addAdminCategory(String(body?.name || ''), actor);
  }

  @Delete('admin/categories/:name')
  deleteCategory(
    @Headers('authorization') auth: string,
    @Param('name') name: string,
  ) {
    const actor = this.service.authenticate(auth, 'admin');
    return this.service.deleteAdminCategory(decodeURIComponent(name), actor);
  }

  @Get('admin/activities')
  adminActivities(@Headers('authorization') auth: string) {
    this.service.authenticate(auth, 'admin');
    return this.service.getAdminActivities();
  }

  @Get('admin/reports')
  adminReports(@Headers('authorization') auth: string) {
    this.service.authenticate(auth, 'admin');
    return this.service.getAdminReports();
  }

  @Patch('admin/reports/:id/status')
  updateReportStatus(
    @Headers('authorization') auth: string,
    @Param('id') id: string,
    @Body() body: { status?: string },
  ) {
    const actor = this.service.authenticate(auth, 'admin');
    return this.service.setReportStatus(id, String(body?.status || ''), actor);
  }

  @Get('admin/config')
  adminConfig(@Headers('authorization') auth: string) {
    this.service.authenticate(auth, 'admin');
    return this.service.getAdminConfig();
  }

  @Patch('admin/config')
  updateAdminConfig(
    @Headers('authorization') auth: string,
    @Body()
    body: {
      platformName?: string;
      supportEmail?: string;
      maintenanceMode?: boolean;
    },
  ) {
    const actor = this.service.authenticate(auth, 'admin');
    return this.service.updateAdminConfig(body, actor);
  }

  @Post('reports')
  createReport(
    @Headers('authorization') auth: string,
    @Body() body: { subject?: string; description?: string },
  ) {
    return this.service.createReport(
      this.service.authenticate(auth, 'user'),
      body,
    );
  }

  @Patch('auth/profile')
  updateProfile(
    @Headers('authorization') auth: string,
    @Body() body: { username?: string },
  ) {
    const user = this.service.authenticate(auth, 'user');
    return this.service.updateProfile(user, body);
  }

  @Post('admin/products')
  createProduct(@Headers('authorization') auth: string, @Body() b: any) {
    this.service.authenticate(auth, 'admin');
    return this.service.createProduct(b);
  }

  @Patch('admin/products/:id')
  updateProduct(
    @Headers('authorization') auth: string,
    @Param('id') id: string,
    @Body() b: any,
  ) {
    this.service.authenticate(auth, 'admin');
    return this.service.updateProduct(id, b);
  }

  @Delete('admin/products/:id')
  deleteProduct(@Headers('authorization') auth: string, @Param('id') id: string) {
    this.service.authenticate(auth, 'admin');
    return this.service.deleteProduct(id);
  }

  @Post('orders')
  checkout(@Headers('authorization') auth: string, @Body() b: any) {
    return this.service.checkout(this.service.authenticate(auth), b);
  }

  @Post('orders/:id/payment-link')
  paymentLink(@Headers('authorization') auth: string, @Param('id') id: string) {
    return this.service.getPaymentLink(id, this.service.authenticate(auth));
  }

  @Post('payments/midtrans/notification')
  midtransNotification(@Body() body: Record<string, unknown>) {
    return this.service.handleMidtransNotification(body);
  }

  @Post('ai/virtual-try-on')
  virtualTryOn(
    @Headers('authorization') auth: string,
    @Body()
    body: {
      modelImage?: string;
      garmentImage?: string;
      pantsImage?: string;
    },
  ) {
    this.service.authenticate(auth, 'user');
    return this.service.runVirtualTryOn(body);
  }

  @Post('ai/try-on-score')
  tryOnScore(
    @Headers('authorization') auth: string,
    @Body()
    body: {
      modelImage?: string;
      garmentImage?: string;
      pantsImage?: string;
      garmentName?: string;
      pantsName?: string;
    },
  ) {
    this.service.authenticate(auth, 'user');
    return this.service.scoreTryOnOutfit(body);
  }

  @Get('orders')
  orders(@Headers('authorization') auth: string) {
    return this.service.getOrders(this.service.authenticate(auth));
  }

  @Patch('admin/orders/:id/shipment')
  updateShipment(
    @Headers('authorization') auth: string,
    @Param('id') id: string,
    @Body() body: { carrierCode?: string; resiNumber?: string },
  ) {
    const actor = this.service.authenticate(auth, 'admin');
    return this.service.updateOrderShipment(id, body, actor);
  }

  @Patch('admin/orders/:id/status')
  updateOrder(
    @Headers('authorization') auth: string,
    @Param('id') id: string,
    @Body() b: { status?: string },
  ) {
    const actor = this.service.authenticate(auth, 'admin');
    return this.service.updateOrderStatus(id, b?.status || '', actor);
  }

  @Get('weather')
  weather(
    @Query('lat') lat?: string,
    @Query('lon') lon?: string,
    @Query('adm4') adm4?: string,
  ) {
    return this.service.getBmkgAndMapsWeather(lat, lon, adm4);
  }

  @Post('ai/recommend')
  recommend(@Body() b: { occasion?: string; mood?: string }) {
    return this.service.getRecommendation(b?.occasion, b?.mood);
  }

  // Endpoint baru untuk chatbot FitBot
  @Post('ai/chat')
  chat(@Body() b: any) {
    return this.service.chatWithAi(b);
  }
}

