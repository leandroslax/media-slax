import { getT } from '@gitroom/react/translation/get.translation.service.backend';

export const dynamic = 'force-dynamic';
import { ReactNode } from 'react';
import loadDynamic from 'next/dynamic';
import { AttributionComponent } from '@gitroom/frontend/components/auth/attribution.component';
import { LogoTextComponent } from '@gitroom/frontend/components/ui/logo-text.component';
import { MantineWrapper } from '@gitroom/react/helpers/mantine.wrapper';
import { Toaster } from '@gitroom/react/toaster/toaster';
const ReturnUrlComponent = loadDynamic(() => import('./return.url.component'));

export default async function AuthLayout({
  children,
}: {
  children: ReactNode;
}) {
  await getT();

  return (
    <MantineWrapper>
      <Toaster />
      <div className="bg-[#08070D] flex flex-1 p-[12px] gap-[12px] min-h-screen w-screen text-white">
        <ReturnUrlComponent />
        <AttributionComponent />
        <div className="flex flex-col py-[40px] px-[24px] flex-1 lg:w-[600px] lg:flex-none rounded-[12px] border border-white/10 bg-[#12101B] text-white">
          <div className="w-full max-w-[440px] mx-auto justify-center gap-[20px] h-full flex flex-col text-white">
            <div>
              <LogoTextComponent />
              <p className="mt-3 text-[13px] leading-relaxed text-white/50">
                Da primeira ideia ao próximo grande conteúdo
              </p>
            </div>
            <div className="flex flex-1 flex-col justify-center">{children}</div>
            <p className="text-[11px] leading-relaxed text-white/30">
              Instância independente do{' '}
              <a
                href="https://github.com/gitroomhq/postiz-app"
                target="_blank"
                rel="noreferrer"
                className="underline decoration-white/20 underline-offset-2 hover:text-white/60"
              >
                Postiz
              </a>{' '}
              (AGPL-3.0). Código-fonte desta instância:{' '}
              <a
                href="https://github.com/leandroslax/media-slax"
                target="_blank"
                rel="noreferrer"
                className="underline decoration-white/20 underline-offset-2 hover:text-white/60"
              >
                github.com/leandroslax/media-slax
              </a>
              .
            </p>
          </div>
        </div>
        <div className="text-[36px] flex-1 pt-[88px] pb-10 hidden lg:flex flex-col items-center text-center">
          <div className="px-8 max-w-[560px]">
            <div className="mx-auto mb-7 inline-flex items-center gap-2 rounded-full border border-white/10 bg-white/[0.04] px-4 py-2 text-[11px] uppercase tracking-[0.22em] text-white/50">
              <span className="h-1.5 w-1.5 rounded-full bg-[#A78BFA]" />
              Media.Slax
            </div>
            <div className="text-[42px] xl:text-[54px] font-semibold leading-[1.05] tracking-tight">
              Da primeira ideia
              <br />
              ao próximo{' '}
              <span className="text-[#C4B5FD]">grande conteúdo</span>
            </div>
            <p className="mx-auto mt-6 max-w-[430px] text-[15px] leading-relaxed text-white/50">
              Planeje, produza e publique nas suas redes com a rotina criativa
              em um só lugar.
            </p>
            <div className="mt-10 flex flex-wrap justify-center gap-2 text-[12px] text-white/60">
              <span className="rounded-full border border-white/10 px-3 py-1.5">
                Calendário editorial
              </span>
              <span className="rounded-full border border-white/10 px-3 py-1.5">
                Agendamento
              </span>
              <span className="rounded-full border border-white/10 px-3 py-1.5">
                Múltiplas redes
              </span>
              <span className="rounded-full border border-white/10 px-3 py-1.5">
                Biblioteca de mídia
              </span>
            </div>
          </div>
          <p className="mt-auto text-[11px] leading-relaxed text-white/25">
            Interface baseada no{' '}
            <a
              href="https://github.com/gitroomhq/postiz-app"
              target="_blank"
              rel="noreferrer"
              className="underline decoration-white/20 underline-offset-2 hover:text-white/60"
            >
              Postiz
            </a>{' '}
            (AGPL-3.0).
          </p>
        </div>
      </div>
    </MantineWrapper>
  );
}
