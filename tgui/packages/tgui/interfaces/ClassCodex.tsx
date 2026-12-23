import { useEffect, useRef } from 'react';
import { resolveAsset } from '../assets';
import { useBackend } from '../backend';
import { Window } from '../layouts';

// The HTML document owns layout, focus, tooltips and search. Only the three
// read-only actions below cross the frame boundary into the TGUI session.
export function ClassCodex() {
  const { act, data } = useBackend();
  const frame = useRef<HTMLIFrameElement>(null);

  // Keep mouseup in the TGUI document even while crossing the sandboxed iframe.
  useEffect(() => {
    const handle = frame.current
      ?.closest('.Window')
      ?.querySelector<HTMLElement>('.TitleBar__dragZone');
    function capture(event: PointerEvent) {
      if (event.button === 0) handle?.setPointerCapture(event.pointerId);
    }
    handle?.addEventListener('pointerdown', capture);
    return () => handle?.removeEventListener('pointerdown', capture);
  }, []);

  function update() {
    frame.current?.contentWindow?.postMessage(
      { type: 'codex-page', data },
      '*',
    );
  }

  useEffect(() => {
    function receive(event: MessageEvent) {
      if (!event.source || event.source !== frame.current?.contentWindow)
        return;
      const message = event.data;
      if (message?.type !== 'codex-action') return;
      const { action, jobId, subId } = message;
      if (action === 'visit' && typeof jobId === 'string') {
        act('visit', typeof subId === 'string' ? { jobId, subId } : { jobId });
      } else if (action === 'back' || action === 'forward') {
        act(action);
      }
    }
    window.addEventListener('message', receive);
    return () => window.removeEventListener('message', receive);
  }, [act]);

  useEffect(update, [data]);

  return (
    <Window hideStatusIcon width={1280} height={840}>
      <Window.Content fitted>
        <iframe
          className="ClassCodex"
          title="Class Codex"
          ref={frame}
          sandbox="allow-scripts"
          src={resolveAsset('rmh-class-codex.html')}
          onLoad={update}
          style={{ display: 'block', width: '100%', height: '100%', border: 0 }}
        />
      </Window.Content>
    </Window>
  );
}
