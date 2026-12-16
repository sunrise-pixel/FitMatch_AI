import { Injectable } from '@nestjs/common';

@Injectable()
export class AppService {
  getHealth() {
    return { status: 'ok', service: 'fitmatch-ai-nestjs-backend' };
  }

  getProducts() {
    return {
      items: [
        {
          id: '1',
          title: 'Casual Earth Tone Set',
          occasion: 'Kuliah',
          price: 285000,
          stock: 10,
        },
        {
          id: '2',
          title: 'Clean & Minimalist',
          occasion: 'Kerja',
          price: 320000,
          stock: 7,
        },
      ],
    };
  }

  login(email = '', password = '') {
    const isAdmin = email.toLowerCase().includes('admin');
    return {
      ok: email.length > 0 && password.length >= 6,
      role: isAdmin ? 'admin' : 'user',
      email,
      message: isAdmin ? 'Login Admin berhasil' : 'Login User berhasil',
    };
  }

  register(name = '', email = '', password = '') {
    return {
      ok: name.length > 0 && email.length > 0 && password.length >= 8,
      role: 'user',
      name,
      email,
      message: 'Registrasi akun berhasil',
    };
  }

  getRecommendation(occasion = 'Kasual', mood = 'Santai') {
    return {
      recommendation: `Rekomendasi outfit ${occasion} dengan nuansa ${mood} siap dipadukan dari lemari pakaianmu.`,
    };
  }

  async getBmkgAndMapsWeather(lat?: string, lon?: string, adm4 = '33.76.01.1001') {
    let locationName = 'Tegal, Jawa Tengah';
    let latitude = lat || '-6.8694';
    let longitude = lon || '109.1402';

    const mapsKey = process.env.GOOGLE_MAPS_API_KEY;
    if (mapsKey && mapsKey !== 'your_google_maps_api_key_here' && lat && lon) {
      try {
        const geoRes = await fetch(
          `https://maps.googleapis.com/maps/api/geocode/json?latlng=${lat},${lon}&key=${mapsKey}&language=id`,
        );
        const geoJson: any = await geoRes.json();
        const first = geoJson?.results?.[0];
        if (first?.formatted_address) {
          locationName = first.formatted_address;
        }
      } catch {}
    }

    try {
      const bmkgRes = await fetch(
        `https://api.bmkg.go.id/publik/prakiraan-cuaca?adm4=${adm4}`,
      );
      const bmkgJson: any = await bmkgRes.json();
      const cuaca = bmkgJson?.data?.[0]?.cuaca?.[0]?.[0];
      const lokasi = bmkgJson?.lokasi;
      if (lokasi?.kotkab && locationName === 'Tegal, Jawa Tengah') {
        locationName = `${lokasi.kecamatan || ''}, ${lokasi.kotkab}`.replace(/^,\s*/, '');
      }
      if (cuaca) {
        return {
          source: 'BMKG + Google Maps',
          location: locationName,
          lat: latitude,
          lon: longitude,
          temperature: cuaca.t ?? 29,
          weatherDesc: cuaca.weather_desc ?? 'Cerah Berawan',
          humidity: cuaca.hu ?? 75,
        };
      }
    } catch {}

    return {
      source: 'BMKG Fallback',
      location: locationName,
      lat: latitude,
      lon: longitude,
      temperature: 29,
      weatherDesc: 'Cerah Berawan',
      humidity: 75,
    };
  }
}
