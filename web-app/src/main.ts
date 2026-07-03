import { NestFactory } from '@nestjs/core';
import { NestExpressApplication } from '@nestjs/platform-express';
import { join } from 'path';
import { AppModule } from './app.module';
import * as session from 'express-session';
// @ts-ignore — hbs has no @types package
import * as hbs from 'hbs';
import { randomBytes } from 'crypto';
import { AppSessionBaseType } from './libs/data-structures/app-session.type';

declare module 'express-session' {
  export interface SessionData extends AppSessionBaseType {}
}

async function bootstrap() {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);

  // Express session middleware setup
  app.use(session({
    secret: process.env.SESSION_SECRET || randomBytes(42).toString('hex'),
    resave: false,
    saveUninitialized: false,
  }));

  app.useStaticAssets(join(__dirname, '..', 'public'));
  app.setBaseViewsDir(join(__dirname, 'views'));
  app.setViewEngine('hbs');

  // Subject VI.1: identify which server is handling the page.
  // Values are populated by the EC2 user-data from instance metadata.
  hbs.registerHelper('serverInfo', () => {
    const id = process.env.SERVER_INSTANCE_ID || 'local';
    const ip = process.env.SERVER_LOCAL_IP || '127.0.0.1';
    return new hbs.SafeString(
      `<div class="position-fixed bottom-0 end-0 m-2 p-2 bg-dark text-light rounded small font-monospace">` +
      `served by <strong>${id}</strong> (${ip})</div>`
    );
  });

  await app.listen(3000);
}
bootstrap();
