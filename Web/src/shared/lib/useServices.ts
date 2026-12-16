import { useQuery } from '@tanstack/react-query'
import { api } from '../api/client'

/** The single list of trades in the system. Any screen that needs trades reads from it. */
export function useServices() {
  const q = useQuery({ queryKey: ['services'], queryFn: api.listServices })
  const list = q.data ?? []
  return {
    all: list,
    active: list.filter((s) => s.active),
    /** The trade's display name (Arabic when known, otherwise the raw name). */
    name: (id: string) => list.find((s) => s.id === id)?.label ?? id,
    isLoading: q.isLoading,
  }
}
