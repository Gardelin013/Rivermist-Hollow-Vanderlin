// RMH: writer for one sheet or scroll. The page preview is built by the
// server from the draft, measured here, and the text can be written only
// while the measured page still fits. The writer adds text to the page, or
// in the edit mode replaces the whole page with the corrected text.
import './RmhBook/locale';
import '../styles/interfaces/RmhScribeStand.scss';
import '../styles/interfaces/RmhBook.scss';
import { type KeyboardEvent, useEffect, useRef, useState } from 'react';
import { Box, Button } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  BookPage,
  PAGE_SIZES,
  type PageMeasure,
  pageKind,
} from './RmhBook/BookPage';
import { RmhLocaleProvider, useRmhText } from './RmhScribeStand/locale';

type Mode = 'append' | 'edit';

type Data = {
  language?: string;
  page_kind: string;
  page_html: string;
  mode: Mode;
  draft: string;
  target: string;
  fields: number;
  has_tool: boolean;
  preview_seq: number;
  revision: number;
  /** Why the page can not be edited: 'legacy', 'signed', or null. */
  edit_block: string | null;
  /** Pen markup of the whole page, for the edit mode. */
  edit_text: string;
  signatures: { token: string; name: string }[];
  /** Longest draft the pen takes, in characters. */
  max_draft?: number;
};

const EDIT_BLOCKS: Record<string, string> = {
  legacy:
    'Этот текст написан не в редакторе страниц: его можно только дополнить.',
  signed: 'На странице чужая подпись: её можно только дополнить.',
};

const INKS: [string, string, string][] = [
  ['Красные', '862F20', '#862f20'],
  ['Синие', '14103F', '#14103f'],
  ['Зелёные', '1A3A1A', '#1a3a1a'],
  ['Золотые', '8B6914', '#8b6914'],
];

/** Faces of pen markup -~key~text~-: label, key, CSS family. Keep in step
 * with rmh_page_fonts in book_fonts.dm and .rmh-font-* in RmhBook.scss. */
const FONTS: [string, string, string][] = [
  ['Книжный', 'book', "'Pterra', serif"],
  ['Готический', 'gothic', "'ALOT Gutenberg B', serif"],
  ['Фрактура', 'fraktur', "'Deutsch Gothic', serif"],
  ['Рукописный', 'script', "'Marck Script', serif"],
  ['Кисть', 'brush', "'Comforter Brush', serif"],
  ['Старинный', 'elder', "'Kamelia', serif"],
  ['Грубый', 'rough', "'VizaviTYGRA', serif"],
];

/** Alignments of pen markup -@key@text@-: label, key. Keep in step with
 * rmh_page_aligns in book_fonts.dm and .rmh-align-* in RmhBook.scss. */
const ALIGNS: [string, string][] = [
  ['По центру', 'center'],
  ['Справа', 'right'],
  ['По ширине', 'justify'],
];

/** Longest draft when the window is not told otherwise. */
const DEFAULT_MAX_DRAFT = 8000;

/** Delay before a changed draft is sent for a new page preview. */
const PREVIEW_DELAY = 400;

/** Typing after a pause this long starts a new step of Ctrl+Z. */
const TYPING_PAUSE = 800;

/** Steps of Ctrl+Z kept for the text box. */
const HISTORY_LIMIT = 200;

/** Where two drafts begin to differ: the caret goes there on undo/redo. */
const firstDifference = (a: string, b: string) => {
  let at = 0;
  while (at < a.length && at < b.length && a[at] === b[at]) {
    at++;
  }
  return at;
};

export function RmhPaperWriter() {
  const { data } = useBackend<Data>();
  const kind = pageKind(data.page_kind);
  const width = PAGE_SIZES[kind].width + 520;
  return (
    <RmhLocaleProvider language={data.language}>
      <Window width={width} height={680} theme="rmh-lawbook" centered>
        <Window.Content>
          <Writer />
        </Window.Content>
      </Window>
    </RmhLocaleProvider>
  );
}

function Writer() {
  const { act, data } = useBackend<Data>();
  const t = useRmhText();
  const kind = pageKind(data.page_kind);
  const [mode, setMode] = useState<Mode>(
    data.mode === 'edit' ? 'edit' : 'append',
  );
  const [draft, setDraft] = useState(data.draft || '');
  const [target, setTarget] = useState(data.target || 'end');
  const [dirty, setDirty] = useState(false);
  const [measure, setMeasure] = useState<PageMeasure>({
    overflow: false,
    scrolls: false,
    fill: 0,
    limit: 0,
  });
  const input = useRef<HTMLTextAreaElement>(null);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  // Sequence of the last draft sent; the server echoes it with its preview.
  const sent = useRef(data.preview_seq || 0);
  const revision = useRef(data.revision);
  // Own history of the text box: buttons set its value from code, which the
  // browser's own undo of a textarea does not follow.
  const undoSteps = useRef<string[]>([]);
  const redoSteps = useRef<string[]>([]);
  const lastTyped = useRef(0);

  const forgetHistory = () => {
    undoSteps.current = [];
    redoSteps.current = [];
    lastTyped.current = 0;
  };

  /** Keeps the current draft as a step before it is replaced by `next`.
   * Typing without a pause joins the step already kept. */
  const remember = (next: string, typed = false) => {
    if (next === draft) {
      return;
    }
    const now = Date.now();
    const joins = typed && now - lastTyped.current < TYPING_PAUSE;
    lastTyped.current = typed ? now : 0;
    redoSteps.current = [];
    if (joins) {
      return;
    }
    undoSteps.current.push(draft);
    if (undoSteps.current.length > HISTORY_LIMIT) {
      undoSteps.current.shift();
    }
  };

  const serverMode: Mode = data.mode === 'edit' ? 'edit' : 'append';
  const serverTarget = data.target || 'end';
  const maxDraft = data.max_draft || DEFAULT_MAX_DRAFT;

  // A write on the server, or a refused edit, starts the draft over.
  useEffect(() => {
    if (data.revision !== revision.current) {
      revision.current = data.revision;
      setMode(serverMode);
      setTarget(serverTarget);
      setDraft(data.draft || '');
      setDirty(false);
      forgetHistory();
    }
  }, [data.revision]);

  // Once the server has every draft sent, its target and mode are the ones
  // Done writes with; follow them if they changed there.
  useEffect(() => {
    if (dirty || data.preview_seq !== sent.current) {
      return;
    }
    if (serverTarget !== target) {
      setTarget(serverTarget);
    }
    if (serverMode !== mode) {
      setMode(serverMode);
    }
  }, [serverTarget, serverMode, data.preview_seq]);

  const send = (nextDraft: string, nextTarget: string, nextMode = mode) => {
    sent.current += 1;
    act('update_draft', {
      draft: nextDraft,
      target: nextTarget,
      mode: nextMode,
      seq: sent.current,
    });
    setDirty(false);
  };

  const switchMode = (nextMode: Mode) => {
    if (nextMode === mode) {
      return;
    }
    const nextDraft = nextMode === 'edit' ? data.edit_text || '' : '';
    setMode(nextMode);
    setDraft(nextDraft);
    setTarget('end');
    forgetHistory();
    send(nextDraft, 'end', nextMode);
  };

  useEffect(() => {
    if (!dirty) {
      return;
    }
    timer.current = setTimeout(() => {
      timer.current = null;
      send(draft, target);
    }, PREVIEW_DELAY);
    return () => {
      if (timer.current !== null) {
        clearTimeout(timer.current);
        timer.current = null;
      }
    };
  }, [dirty, draft, target, mode]);

  const change = (nextDraft: string, nextTarget = target, typed = false) => {
    remember(nextDraft, typed);
    setDraft(nextDraft);
    setTarget(nextTarget);
    setDirty(true);
  };

  /** Puts back a draft from one history and keeps the current in the other. */
  const step = (from: string[], to: string[]) => {
    const restored = from.pop();
    if (restored === undefined) {
      return;
    }
    to.push(draft);
    lastTyped.current = 0;
    setDraft(restored);
    setDirty(true);
    const caret = firstDifference(draft, restored);
    const node = input.current;
    requestAnimationFrame(() => node?.setSelectionRange(caret, caret));
  };

  const undo = () => step(undoSteps.current, redoSteps.current);
  const redo = () => step(redoSteps.current, undoSteps.current);

  // event.code, not event.key: with a Cyrillic layout Ctrl+Z gives 'я'.
  const onKeyDown = (event: KeyboardEvent<HTMLTextAreaElement>) => {
    if (!(event.ctrlKey || event.metaKey) || event.altKey) {
      return;
    }
    if (event.code === 'KeyZ' && !event.shiftKey) {
      event.preventDefault();
      undo();
    } else if (
      (event.code === 'KeyZ' && event.shiftKey) ||
      event.code === 'KeyY'
    ) {
      event.preventDefault();
      redo();
    }
  };

  /** Puts `start` and `end` around the selection, keeping it selected. */
  const insert = (start: string, end = '') => {
    const node = input.current;
    const from = node?.selectionStart ?? draft.length;
    const to = node?.selectionEnd ?? draft.length;
    const selected = draft.slice(from, to);
    const next =
      draft.slice(0, from) + start + selected + end + draft.slice(to);
    if (next.length > maxDraft) {
      node?.focus();
      return;
    }
    change(next);
    requestAnimationFrame(() => {
      if (!node) {
        return;
      }
      node.focus();
      const caret = from + start.length;
      node.setSelectionRange(caret, caret + selected.length);
    });
  };

  /** Puts `prefix` at the start of the line with the caret: headings are
   * read only there. */
  const insertLineStart = (prefix: string) => {
    const node = input.current;
    const from = node?.selectionStart ?? draft.length;
    const to = node?.selectionEnd ?? draft.length;
    const lineStart = from > 0 ? draft.lastIndexOf('\n', from - 1) + 1 : 0;
    const next = draft.slice(0, lineStart) + prefix + draft.slice(lineStart);
    if (next.length > maxDraft) {
      node?.focus();
      return;
    }
    change(next);
    requestAnimationFrame(() => {
      if (!node) {
        return;
      }
      node.focus();
      node.setSelectionRange(from + prefix.length, to + prefix.length);
    });
  };

  /** Puts a %f or %s token after the selection, followed by a space unless
   * a space or the line end already follows: only then is it read. */
  const insertToken = (token: string) => {
    const node = input.current;
    const at = node?.selectionEnd ?? draft.length;
    const after = draft.charAt(at);
    const text = !after || /\s/.test(after) ? token : `${token} `;
    const next = draft.slice(0, at) + text + draft.slice(at);
    if (next.length > maxDraft) {
      node?.focus();
      return;
    }
    change(next);
    requestAnimationFrame(() => {
      if (!node) {
        return;
      }
      node.focus();
      const caret = at + text.length;
      node.setSelectionRange(caret, caret);
    });
  };

  // The preview on screen belongs to the draft in the text box.
  const fresh = !dirty && data.preview_seq === sent.current;
  const editing = mode === 'edit';
  const hasText = draft.trim().length > 0;
  // An edit may also empty the page; it only needs to change something.
  const changed = editing ? draft !== (data.edit_text || '') : hasText;
  const canWrite = fresh && changed && data.has_tool && !measure.overflow;
  const editBlock = data.edit_block ? EDIT_BLOCKS[data.edit_block] : null;
  const percent = Math.min(999, Math.round(measure.fill * 100));
  let meterClass = 'RmhWriter__meterFill';
  if (measure.overflow) {
    meterClass += ' RmhWriter__meterFill--full';
  } else if (measure.fill > 0.85) {
    meterClass += ' RmhWriter__meterFill--warn';
  }

  const targets = ['end'];
  for (let field = 1; field <= (data.fields || 0); field++) {
    targets.push(String(field));
  }

  return (
    <Box className="RmhWriter">
      <Box className="RmhWriter__input">
        <Box className="RmhWriter__toolbar">
          <Button
            icon="feather"
            selected={!editing}
            onClick={() => switchMode('append')}
          >
            {t('Дописать')}
          </Button>
          <Button
            icon="pen"
            selected={editing}
            disabled={!editing && !!editBlock}
            tooltip={editBlock ? t(editBlock) : undefined}
            onClick={() => switchMode('edit')}
          >
            {t('Править страницу')}
          </Button>
        </Box>
        <Box className="RmhWriter__toolbar">
          <Button onClick={() => insert('**', '**')}>{t('Жирный')}</Button>
          <Button onClick={() => insert('*', '*')}>{t('Курсив')}</Button>
          <Button onClick={() => insertLineStart('# ')}>
            {t('Заголовок')}
          </Button>
          <Button onClick={() => insert('((', '))')}>{t('Мелко')}</Button>
          <Button onClick={() => insert('\n---\n')}>{t('Черта')}</Button>
          <Button onClick={() => insert('\n* ')}>{t('Список')}</Button>
          <Button onClick={() => insert('\n1. ')}>{t('Нумерованный')}</Button>
          <Button onClick={() => insertToken('%f')}>{t('Поле')}</Button>
          <Button onClick={() => insertToken('%s')}>{t('Подпись')}</Button>
        </Box>
        <Box className="RmhWriter__toolbar">
          <span className="RmhWriter__label">{t('Чернила:')}</span>
          {INKS.map(([name, code, color]) => (
            <Button key={code} onClick={() => insert(`-=${code}`, '=-')}>
              <span className="RmhWriter__ink" style={{ background: color }} />
              {t(name)}
            </Button>
          ))}
        </Box>
        <Box className="RmhWriter__toolbar">
          <span className="RmhWriter__label">{t('Шрифт:')}</span>
          {FONTS.map(([name, key, family]) => (
            <Button
              key={key}
              tooltip={t(
                'Выдели текст и нажми, чтобы написать его этим шрифтом',
              )}
              onClick={() => insert(`-~${key}~`, '~-')}
            >
              <span style={{ fontFamily: family }}>{t(name)}</span>
            </Button>
          ))}
        </Box>
        <Box className="RmhWriter__toolbar">
          <span className="RmhWriter__label">{t('Выравнивание:')}</span>
          {ALIGNS.map(([name, key]) => (
            <Button
              key={key}
              tooltip={t('Выдели строки и нажми, чтобы выровнять их')}
              onClick={() => insert(`-@${key}@`, '@-')}
            >
              {t(name)}
            </Button>
          ))}
        </Box>
        {!editing && targets.length > 1 && (
          <Box className="RmhWriter__toolbar">
            <span className="RmhWriter__label">{t('Куда писать:')}</span>
            <select
              value={target}
              onChange={(event) => change(draft, event.target.value)}
            >
              {targets.map((value) => (
                <option key={value} value={value}>
                  {value === 'end' ? t('В конец') : t('Поле {0}', value)}
                </option>
              ))}
            </select>
          </Box>
        )}
        <textarea
          ref={input}
          className="RmhWriter__textarea"
          value={draft}
          maxLength={maxDraft}
          placeholder={editing ? t('Страница пуста.') : t('Пишите здесь…')}
          onChange={(event) => change(event.target.value, target, true)}
          onKeyDown={onKeyDown}
        />
        <Box className="RmhWriter__meter">
          <Box
            className={meterClass}
            style={{ width: `${Math.min(100, percent)}%` }}
          />
        </Box>
        <Box className="RmhWriter__status">
          {fresh
            ? t('Страница заполнена на {0}%', percent)
            : t('Обновляю предпросмотр…')}
          {' · '}
          {editing
            ? t('Правка заменит весь текст страницы.')
            : t('Новый текст ляжет в конец страницы или в поле.')}
        </Box>
        {editing && data.signatures.length > 0 && (
          <Box className="RmhWriter__status">
            {t('Подписи:')}{' '}
            {data.signatures
              .map((signature) => `${signature.token} — ${signature.name}`)
              .join(', ')}
          </Box>
        )}
        {measure.overflow && (
          <div className="RmhWriter__warning" role="alert">
            {t('Текста на странице слишком много. Сократи и/или перенеси.')}
          </div>
        )}
        {!data.has_tool && (
          <Box className="RmhWriter__warning">
            {t('Нужно перо или шип в руке.')}
          </Box>
        )}
        <Box className="RmhWriter__actions">
          <Button
            color="good"
            icon="feather"
            disabled={!canWrite}
            onClick={() =>
              act('write', {
                draft,
                target,
                mode,
                seq: sent.current,
                fits: !measure.overflow,
              })
            }
          >
            {t('Готово')}
          </Button>
          <Button
            icon="eraser"
            disabled={!hasText}
            onClick={() => {
              remember('');
              setDraft('');
              send('', target);
            }}
          >
            {t('Очистить')}
          </Button>
          {editing && (
            <Button
              icon="undo"
              disabled={!changed}
              onClick={() => {
                const original = data.edit_text || '';
                remember(original);
                setDraft(original);
                send(original, target);
              }}
            >
              {t('Вернуть как было')}
            </Button>
          )}
          <Button icon="question-circle" onClick={() => act('help')}>
            {t('Справка')}
          </Button>
          <Button color="bad" icon="times" onClick={() => act('close')}>
            {t('Закрыть')}
          </Button>
        </Box>
      </Box>
      <Box className="RmhWriter__preview">
        <Box className="RmhWriter__previewTitle">
          {t('Как будет на странице')}
          {' · '}
          {kind === 'scroll' ? t('Свиток') : t('Лист книги')}
        </Box>
        <BookPage
          html={data.page_html}
          kind={kind}
          showLimit
          onMeasure={setMeasure}
        />
      </Box>
    </Box>
  );
}
