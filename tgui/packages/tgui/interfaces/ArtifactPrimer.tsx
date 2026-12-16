import { useState } from 'react';
import { Box, Input } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Language = 'ru' | 'en';
type Chapter = [
  title: string,
  ...sections: [question: string, answer: string][],
];
type PrimerData = {
  initialLanguage: Language;
  chapters: Record<string, Record<Language, Chapter>>;
};

const languages = { ru: 'Русский', en: 'English' } as const;

// The same chapter stays open when the reader changes language. Both editions
// use the RecipeBook styles without loading the shared crafting recipe database.
export const ArtifactPrimer = () => {
  const { data } = useBackend<PrimerData>();
  const { chapters, initialLanguage } = data;
  const [language, setLanguage] = useState(initialLanguage);
  const [page, setPage] = useState(Object.keys(chapters)[0]);
  const [search, setSearch] = useState('');
  const russian = language === 'ru';
  const [title, ...sections] = chapters[page][language];
  const query = search.trim().toLowerCase();
  const results = Object.entries(chapters).filter(
    ([, chapter]) =>
      !query ||
      [chapter.ru, chapter.en].some((terms) =>
        terms.flat().join(' ').toLowerCase().includes(query),
      ),
  );

  return (
    <Window
      title={russian ? 'Руководство артефактора' : 'The Artificer’s Primer'}
      width={820}
      height={600}
    >
      <Window.Content>
        <div className="RecipeBook RecipeBook__root">
          <div className="RecipeBook__sidebar">
            <div className="RecipeBook__search-wrap">
              <Input
                fluid
                className="RecipeBook__search"
                placeholder={russian ? 'Поиск…' : 'Search…'}
                value={search}
                onChange={setSearch}
              />
            </div>
            <div className="RecipeBook__cat-strip-wrap">
              <div className="RecipeBook__cat-strip">
                {(['ru', 'en'] as const).map((id) => (
                  <button
                    type="button"
                    key={id}
                    className={`RecipeBook__cat-pill${id === language ? ' active' : ''}`}
                    aria-pressed={id === language}
                    onClick={() => setLanguage(id)}
                  >
                    {languages[id]}
                  </button>
                ))}
              </div>
            </div>
            <div className="RecipeBook__recipe-list">
              {results.map(([id, chapter]) => (
                <button
                  type="button"
                  key={id}
                  className={`RecipeBook__recipe-entry${id === page ? ' active' : ''}`}
                  style={{
                    display: 'block',
                    width: '100%',
                    fontFamily: 'inherit',
                    fontSize: 'inherit',
                    textAlign: 'left',
                    borderWidth: '0 0 1px',
                    backgroundColor: page === id ? undefined : 'transparent',
                  }}
                  aria-current={page === id ? 'page' : undefined}
                  onClick={() => setPage(id)}
                >
                  {chapter[language][0]}
                </button>
              ))}
              {!results.length && (
                <div className="RecipeBook__no-match">
                  {russian ? 'Ничего не найдено.' : 'No matches.'}
                </div>
              )}
            </div>
          </div>
          <div className="RecipeBook__main">
            <div className="RecipeBook__detail-pane" key={page} lang={language}>
              <div className="RecipeBook__detail-title">{title}</div>
              <span className="RecipeBook__badge">
                {russian ? 'Артефактное дело' : 'Artificing'}
              </span>
              <div className="RecipeBook__hr" />
              <Box className="RecipeBook__lore-content">
                {sections.map(([question, answer]) => (
                  <div key={question}>
                    <h2>{question}</h2>
                    <p>{answer}</p>
                  </div>
                ))}
              </Box>
            </div>
          </div>
        </div>
      </Window.Content>
    </Window>
  );
};
