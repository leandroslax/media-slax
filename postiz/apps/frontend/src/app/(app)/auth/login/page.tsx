export const dynamic = 'force-dynamic';
import { Login } from '@gitroom/frontend/components/auth/login';
import { Metadata } from 'next';
export const metadata: Metadata = {
  title: 'Media.Slax — Entrar',
  description: 'Da primeira ideia ao próximo grande conteúdo',
};
export default async function Auth() {
  return <Login />;
}
