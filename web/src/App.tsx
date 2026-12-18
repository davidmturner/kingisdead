import { useEffect, useState } from 'react'
import { Game } from './Game'
import { NewGame } from './NewGame'

// Two screens, chosen by the address: #/ to set up a game, #/game/<id> to
// play it. A game's address can be reopened after a page reload.
function useRoute() {
  const [hash, setHash] = useState(location.hash)
  useEffect(() => {
    const onChange = () => setHash(location.hash)
    addEventListener('hashchange', onChange)
    return () => removeEventListener('hashchange', onChange)
  }, [])
  return hash
}

export default function App() {
  const route = useRoute()
  const match = /^#\/game\/([0-9a-f]+)$/.exec(route)
  if (match) return <Game id={match[1]} />
  return <NewGame onStarted={(id) => (location.hash = `#/game/${id}`)} />
}
