import {
  applicationDefault,
  getApps,
  initializeApp,
} from 'firebase-admin/app';
import { getAuth, type Auth, type DecodedIdToken } from 'firebase-admin/auth';
import {
  Injectable,
  Logger,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

@Injectable()
export class FirebaseAdminService {
  private readonly logger = new Logger(FirebaseAdminService.name);
  private firebaseAuth: Auth | null = null;

  constructor(config: ConfigService) {
    const projectId =
      config.get<string>('FIREBASE_PROJECT_ID') || 'fitmatch-ai-700de';

    try {
      const appName = 'fitmatch-ai-auth';
      const app =
        getApps().find((candidate) => candidate.name === appName) ??
        initializeApp(
          {
            credential: applicationDefault(),
            projectId,
          },
          appName,
        );
      this.firebaseAuth = getAuth(app);
    } catch (error) {
      const detail = error instanceof Error ? error.message : String(error);
      this.logger.error(`Firebase Admin initialization failed: ${detail}`);
    }
  }

  async verifyIdToken(idToken: string): Promise<DecodedIdToken> {
    if (!this.firebaseAuth) {
      throw new ServiceUnavailableException(
        'Firebase Admin belum dikonfigurasi. Atur FIREBASE_PROJECT_ID dan Application Default Credentials.',
      );
    }

    try {
      return await this.firebaseAuth.verifyIdToken(idToken, true);
    } catch (error) {
      const detail = error instanceof Error ? error.message : String(error);
      const code =
        typeof error === 'object' &&
        error !== null &&
        'code' in error &&
        typeof error.code === 'string'
          ? error.code
          : '';
      if (
        /default credentials|application default|invalid credential|permission denied|insufficient permission|authentication scopes|configuration-not-found|project-not-found|identitytoolkit.*not enabled/i.test(
          `${code} ${detail}`,
        )
      ) {
        this.logger.error(
          'Firebase Authentication is not configured or ADC lacks permission.',
        );
        throw new ServiceUnavailableException(
          'Firebase Authentication belum siap. Periksa konfigurasi project, aktifkan Google Sign-In, dan pastikan ADC backend memiliki izin Firebase Authentication.',
        );
      }
      throw new UnauthorizedException(
        'Firebase ID token tidak valid, kedaluwarsa, atau telah dicabut.',
      );
    }
  }
}
