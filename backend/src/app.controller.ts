import { Body, Controller, Get, Post, Query } from '@nestjs/common';
import { AppService } from './app.service';

@Controller()
export class AppController {
  constructor(private readonly appService: AppService) {}

  @Get('health')
  getHealth() {
    return this.appService.getHealth();
  }

  @Get('products')
  getProducts() {
    return this.appService.getProducts();
  }

  @Get('weather')
  getWeather(
    @Query('lat') lat?: string,
    @Query('lon') lon?: string,
    @Query('adm4') adm4?: string,
  ) {
    return this.appService.getBmkgAndMapsWeather(lat, lon, adm4);
  }

  @Post('auth/login')
  login(@Body() body: { email?: string; password?: string }) {
    return this.appService.login(body?.email, body?.password);
  }

  @Post('auth/register')
  register(
    @Body() body: { name?: string; email?: string; password?: string },
  ) {
    return this.appService.register(body?.name, body?.email, body?.password);
  }

  @Post('ai/recommend')
  getRecommendation(@Body() body: { occasion?: string; mood?: string }) {
    return this.appService.getRecommendation(body?.occasion, body?.mood);
  }
}
