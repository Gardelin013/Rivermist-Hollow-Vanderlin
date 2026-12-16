import { expect, spyOn, test } from 'bun:test';
import { dragStartHandler, resizeStartHandler } from './drag';

const gestures = [
  { name: 'moving the window', start: dragStartHandler, property: 'pos' },
  {
    name: 'resizing the window',
    start: resizeStartHandler(1, 1),
    property: 'size',
  },
];

for (const { name, start, property } of gestures) {
  test(`middle click keeps its default behavior instead of ${name}`, () => {
    const winset = spyOn(Byond, 'winset');
    try {
      const down = new MouseEvent('mousedown', {
        button: 1,
        buttons: 4,
        cancelable: true,
      });
      const move = new MouseEvent('mousemove', {
        buttons: 4,
        cancelable: true,
        screenX: 20,
        screenY: 30,
      });
      start(down);
      document.dispatchEvent(move);
      document.dispatchEvent(new MouseEvent('mouseup', { button: 1 }));

      expect(down.defaultPrevented).toBe(false);
      expect(move.defaultPrevented).toBe(false);
      expect(winset).not.toHaveBeenCalled();
    } finally {
      winset.mockRestore();
    }
  });

  test(`the primary button still starts ${name}`, () => {
    const winset = spyOn(Byond, 'winset');
    try {
      const down = new MouseEvent('mousedown', {
        button: 0,
        buttons: 1,
        cancelable: true,
      });
      start(down);
      document.dispatchEvent(
        new MouseEvent('mousemove', { buttons: 1, screenX: 20, screenY: 30 }),
      );
      document.dispatchEvent(
        new MouseEvent('mouseup', { button: 0, screenX: 20, screenY: 30 }),
      );

      expect(down.defaultPrevented).toBe(true);
      expect(winset).toHaveBeenCalledWith(
        Byond.windowId,
        expect.objectContaining({ [property]: expect.any(String) }),
      );
    } finally {
      winset.mockRestore();
    }
  });
}
