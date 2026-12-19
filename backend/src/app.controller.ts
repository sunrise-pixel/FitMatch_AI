import {
  Body,
  Controller,
  Delete,
  Get,
  Headers,
  Param,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { AppService } from './app.service';

@Controller()
export class AppController {
  constructor(private readonly service: AppService) {}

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

  @Post('auth/register')
  register(@Body() b: { name?: string; email?: string; password?: string }) {
    return this.service.register(b?.name, b?.email, b?.password);
  }

  @Post('auth/login')
  login(@Body() b: { email?: string; password?: string; role?: string }) {
    return this.service.login(b?.email, b?.password, b?.role);
  }

  @Post('auth/logout')
  logout(@Headers('authorization') auth?: string) {
    return this.service.logout(auth);
  }

  @Get('auth/me')
  me(@Headers('authorization') auth?: string) {
    return this.service.getProfile(this.service.authenticate(auth));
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
    this.service.authenticate(auth, 'admin');
    return this.service.updateOrderShipment(id, body);
  }

  @Patch('admin/orders/:id/status')
  updateOrder(
    @Headers('authorization') auth: string,
    @Param('id') id: string,
    @Body() b: { status?: string },
  ) {
    this.service.authenticate(auth, 'admin');
    return this.service.updateOrderStatus(id, b?.status || '');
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

