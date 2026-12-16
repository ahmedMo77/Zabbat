import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { HashRouter, Route, Routes } from 'react-router-dom'
import { AuthProvider } from '../features/auth/AuthContext'
import { LoginPage } from '../features/auth/LoginPage'
import { ConflictsPage } from '../features/conflicts/ConflictsPage'
import { CustomersPage } from '../features/customers/CustomersPage'
import { DashboardPage } from '../features/dashboard/DashboardPage'
import { RatingsPage } from '../features/ratings/RatingsPage'
import { RequestDetailsPage } from '../features/requests/RequestDetailsPage'
import { RequestsPage } from '../features/requests/RequestsPage'
import { ServicesPage } from '../features/services/ServicesPage'
import { SettingsPage } from '../features/settings/SettingsPage'
import { TechniciansPage } from '../features/technicians/TechniciansPage'
import { Link } from 'react-router-dom'
import { Layout } from './Layout'

const queryClient = new QueryClient()

export function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <AuthProvider>
        <HashRouter>
          <Routes>
            <Route path="/login" element={<LoginPage />} />
            <Route element={<Layout />}>
              <Route index element={<DashboardPage />} />
              <Route path="requests" element={<RequestsPage />} />
              <Route path="requests/:id" element={<RequestDetailsPage />} />
              <Route path="conflicts" element={<ConflictsPage />} />
              <Route path="technicians" element={<TechniciansPage />} />
              <Route path="services" element={<ServicesPage />} />
              <Route path="customers" element={<CustomersPage />} />
              <Route path="ratings" element={<RatingsPage />} />
              <Route path="settings" element={<SettingsPage />} />
              <Route path="*" element={<p>الصفحة مش موجودة. <Link to="/">الرجوع للرئيسية</Link></p>} />
            </Route>
          </Routes>
        </HashRouter>
      </AuthProvider>
    </QueryClientProvider>
  )
}
