import { useEffect, useState } from 'react'
import './App.css'

const API_BASE = import.meta.env.VITE_API_BASE_URL || 'http://localhost:5000/api/admin'

const navItems = [
  { id: 'overview', label: 'Overview' },
  { id: 'users', label: 'Users' },
  { id: 'modules', label: 'Learning Modules' },
  { id: 'submodules', label: 'Sub Modules' },
  { id: 'reports', label: 'Reports' },
  { id: 'settings', label: 'Settings' },
]

const emptyModuleForm = {
  title: '',
  slug: '',
  type: '',
  lessonMode: '',
  description: '',
  tokenRules: '',
  order: 0,
  isActive: true,
}

function toSlug(value) {
  return value
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9\s-]/g, '')
    .replace(/\s+/g, '-')
    .replace(/-+/g, '-')
}

function App() {
  const [activeView, setActiveView] = useState('overview')
  const [overview, setOverview] = useState({ stats: [], activities: [] })
  const [users, setUsers] = useState([])
  const [modules, setModules] = useState([])
  const [submoduleGroups, setSubmoduleGroups] = useState([])
  const [reports, setReports] = useState({ insights: [], recommendation: null })
  const [settings, setSettings] = useState(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [moduleForm, setModuleForm] = useState(emptyModuleForm)
  const [moduleFormMode, setModuleFormMode] = useState('create')
  const [moduleFormOpen, setModuleFormOpen] = useState(false)
  const [moduleSaving, setModuleSaving] = useState(false)
  const [moduleMessage, setModuleMessage] = useState('')

  useEffect(() => {
    loadAdminData()
  }, [])

  async function loadAdminData() {
    setLoading(true)
    setError('')

    try {
      const [
        overviewRes,
        usersRes,
        modulesRes,
        submodulesRes,
        reportsRes,
        settingsRes,
      ] = await Promise.all([
        fetch(`${API_BASE}/overview`),
        fetch(`${API_BASE}/users`),
        fetch(`${API_BASE}/modules`),
        fetch(`${API_BASE}/submodules`),
        fetch(`${API_BASE}/reports`),
        fetch(`${API_BASE}/settings`),
      ])

      const responses = [
        overviewRes,
        usersRes,
        modulesRes,
        submodulesRes,
        reportsRes,
        settingsRes,
      ]

      const failed = responses.find((res) => !res.ok)
      if (failed) {
        throw new Error(`Admin API request failed with status ${failed.status}`)
      }

      const [
        overviewData,
        usersData,
        modulesData,
        submodulesData,
        reportsData,
        settingsData,
      ] = await Promise.all(responses.map((res) => res.json()))

      setOverview(overviewData)
      setUsers(usersData)
      setModules(modulesData)
      setSubmoduleGroups(submodulesData)
      setReports(reportsData)
      setSettings(settingsData)
    } catch (fetchError) {
      setError(fetchError.message || 'Failed to load dashboard data.')
    } finally {
      setLoading(false)
    }
  }

  function openCreateModuleForm() {
    setModuleForm(emptyModuleForm)
    setModuleFormMode('create')
    setModuleMessage('')
    setModuleFormOpen(true)
  }

  function openEditModuleForm(module) {
    setModuleForm({
      id: module._id,
      title: module.title || '',
      slug: module.slug || '',
      type: module.type || '',
      lessonMode: module.lessonMode || '',
      description: module.description || '',
      tokenRules: (module.tokenRules || []).join('\n'),
      order: module.order || 0,
      isActive: Boolean(module.isActive),
    })
    setModuleFormMode('edit')
    setModuleMessage('')
    setModuleFormOpen(true)
  }

  async function handleModuleSubmit(event) {
    event.preventDefault()
    setModuleSaving(true)
    setModuleMessage('')

    try {
      const payload = {
        title: moduleForm.title.trim(),
        slug: moduleForm.slug.trim(),
        type: moduleForm.type.trim(),
        lessonMode: moduleForm.lessonMode.trim(),
        description: moduleForm.description.trim(),
        tokenRules: moduleForm.tokenRules
          .split(/\r?\n|,/)
          .map((item) => item.trim())
          .filter(Boolean),
        order: Number(moduleForm.order) || 0,
        isActive: Boolean(moduleForm.isActive),
      }

      const url =
        moduleFormMode === 'create'
          ? `${API_BASE}/modules`
          : `${API_BASE}/modules/${moduleForm.id}`

      const method = moduleFormMode === 'create' ? 'POST' : 'PATCH'

      const response = await fetch(url, {
        method,
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify(payload),
      })

      const data = await response.json()
      if (!response.ok) {
        throw new Error(data.message || 'Failed to save module.')
      }

      setModuleMessage(
        moduleFormMode === 'create'
          ? 'Module created successfully.'
          : 'Module updated successfully.'
      )
      setModuleFormOpen(false)
      await loadAdminData()
    } catch (submitError) {
      setModuleMessage(submitError.message || 'Failed to save module.')
    } finally {
      setModuleSaving(false)
    }
  }

  return (
    <div className="admin-shell">
      <aside className="sidebar">
        <div className="brand">
          <div className="brand-mark">SP</div>
          <div>
            <p className="eyebrow">Admin Panel</p>
            <h1>SPEAK 2 PLAY</h1>
          </div>
        </div>

        <nav className="nav">
          {navItems.map((item) => (
            <button
              key={item.id}
              type="button"
              className={`nav-item ${activeView === item.id ? 'active' : ''}`}
              onClick={() => setActiveView(item.id)}
            >
              {item.label}
            </button>
          ))}
        </nav>

        <div className="sidebar-card">
          <p className="card-label">Backend Status</p>
          <h3>{loading ? 'Connecting...' : error ? 'Connection issue' : 'Connected'}</h3>
          <p>
            {error
              ? 'Check if the Node backend is running on the configured admin API base URL.'
              : 'Dashboard data is loading from the Express backend and MongoDB.'}
          </p>
        </div>
      </aside>

      <main className="content">
        <section className="topbar">
          <div>
            <p className="eyebrow">Web Based System</p>
            <h2>{titleForView(activeView)}</h2>
          </div>
          <div className="topbar-actions">
            <button className="ghost-btn" onClick={loadAdminData}>Refresh</button>
            {activeView === 'modules' ? (
              <button className="primary-btn" onClick={openCreateModuleForm}>
                Create Module
              </button>
            ) : (
              <button className="primary-btn">{primaryActionForView(activeView)}</button>
            )}
          </div>
        </section>

        {moduleMessage ? (
          <section className={`panel message-panel ${moduleMessage.includes('successfully') ? 'success-panel' : 'error-panel'}`}>
            <p>{moduleMessage}</p>
          </section>
        ) : null}

        {error ? (
          <section className="panel error-panel">
            <p className="card-label">Error</p>
            <h3>Could not load admin data</h3>
            <p>{error}</p>
            <code>{API_BASE}</code>
          </section>
        ) : loading ? (
          <section className="panel loading-panel">
            <p className="card-label">Loading</p>
            <h3>Fetching dashboard data...</h3>
            <p>The admin panel is connecting to the backend APIs.</p>
          </section>
        ) : (
          <>
            {activeView === 'overview' && (
              <OverviewView stats={overview.stats} activities={overview.activities} />
            )}
            {activeView === 'users' && <UsersView users={users} />}
            {activeView === 'modules' && (
              <ModulesView
                modules={modules}
                onCreateModule={openCreateModuleForm}
                onEditModule={openEditModuleForm}
              />
            )}
            {activeView === 'submodules' && (
              <SubmodulesView submoduleGroups={submoduleGroups} />
            )}
            {activeView === 'reports' && <ReportsView reports={reports} />}
            {activeView === 'settings' && <SettingsView settings={settings} />}
          </>
        )}
      </main>

      {moduleFormOpen ? (
        <div className="modal-backdrop" onClick={() => setModuleFormOpen(false)}>
          <div className="modal-card" onClick={(event) => event.stopPropagation()}>
            <div className="panel-head">
              <div>
                <p className="eyebrow">Learning Module</p>
                <h3>{moduleFormMode === 'create' ? 'Create Module' : 'Edit Module'}</h3>
              </div>
              <button className="ghost-btn small" onClick={() => setModuleFormOpen(false)}>
                Close
              </button>
            </div>

            <form className="form-grid" onSubmit={handleModuleSubmit}>
              <label>
                <span>Title</span>
                <input
                  value={moduleForm.title}
                  onChange={(event) =>
                    setModuleForm((current) => {
                      const nextTitle = event.target.value
                      const next = { ...current, title: nextTitle }

                      if (
                        moduleFormMode === 'create' ||
                        current.slug === '' ||
                        current.slug === toSlug(current.title)
                      ) {
                        next.slug = toSlug(nextTitle)
                      }

                      return next
                    })
                  }
                  required
                />
              </label>

              <label>
                <span>Slug</span>
                <input
                  value={moduleForm.slug}
                  onChange={(event) =>
                    setModuleForm((current) => ({ ...current, slug: event.target.value }))
                  }
                  required
                />
              </label>

              <label>
                <span>Type</span>
                <input
                  value={moduleForm.type}
                  onChange={(event) =>
                    setModuleForm((current) => ({ ...current, type: event.target.value }))
                  }
                />
              </label>

              <label>
                <span>Order</span>
                <input
                  type="number"
                  value={moduleForm.order}
                  onChange={(event) =>
                    setModuleForm((current) => ({ ...current, order: event.target.value }))
                  }
                />
              </label>

              <label className="full-field">
                <span>Lesson Mode</span>
                <input
                  value={moduleForm.lessonMode}
                  onChange={(event) =>
                    setModuleForm((current) => ({ ...current, lessonMode: event.target.value }))
                  }
                />
              </label>

              <label className="full-field">
                <span>Description</span>
                <textarea
                  rows="4"
                  value={moduleForm.description}
                  onChange={(event) =>
                    setModuleForm((current) => ({ ...current, description: event.target.value }))
                  }
                />
              </label>

              <label className="full-field">
                <span>Token Rules</span>
                <textarea
                  rows="4"
                  value={moduleForm.tokenRules}
                  onChange={(event) =>
                    setModuleForm((current) => ({ ...current, tokenRules: event.target.value }))
                  }
                  placeholder={'Lesson: Free\nAI practice: 5\nFull report: 10'}
                />
              </label>

              <label className="toggle-field full-field">
                <input
                  type="checkbox"
                  checked={moduleForm.isActive}
                  onChange={(event) =>
                    setModuleForm((current) => ({ ...current, isActive: event.target.checked }))
                  }
                />
                <span>Module is active</span>
              </label>

              <div className="form-actions full-field">
                <button type="button" className="ghost-btn" onClick={() => setModuleFormOpen(false)}>
                  Cancel
                </button>
                <button type="submit" className="primary-btn" disabled={moduleSaving}>
                  {moduleSaving
                    ? 'Saving...'
                    : moduleFormMode === 'create'
                      ? 'Create Module'
                      : 'Save Changes'}
                </button>
              </div>
            </form>
          </div>
        </div>
      ) : null}
    </div>
  )
}

function OverviewView({ stats, activities }) {
  return (
    <div className="view-stack">
      <section className="hero-panel">
        <div className="hero-copy">
          <span className="hero-chip">Learning Zone CMS</span>
          <h3>Handle users, modules, and sub-modules without touching the mobile app UI.</h3>
          <p>
            This React admin panel is now powered by dedicated LearningModule,
            SubModule, and report controllers.
          </p>
        </div>
        <div className="hero-metrics">
          {stats.map((stat) => (
            <article className="metric-card" key={stat.label}>
              <p>{stat.label}</p>
              <strong>{stat.value}</strong>
              <span>{stat.note}</span>
            </article>
          ))}
        </div>
      </section>

      <section className="grid-two">
        <div className="panel">
          <div className="panel-head">
            <div>
              <p className="eyebrow">Quick Summary</p>
              <h3>Platform health</h3>
            </div>
          </div>
          <div className="builder-grid">
            <div className="builder-card">
              <p className="card-label">Users</p>
              <h4>Player token health</h4>
              <p>Track low-token users, wallet balance, and current learning progress from the real user collection.</p>
            </div>
            <div className="builder-card">
              <p className="card-label">Modules</p>
              <h4>Learning structure</h4>
              <p>Create and edit modules directly against the LearningModule controller and MongoDB collection.</p>
            </div>
            <div className="builder-card">
              <p className="card-label">Reports</p>
              <h4>Admin intelligence</h4>
              <p>Use backend-generated insights to shape retention and token-spend decisions.</p>
            </div>
          </div>
        </div>

        <div className="panel">
          <div className="panel-head">
            <div>
              <p className="eyebrow">Recent Activity</p>
              <h3>Operational timeline</h3>
            </div>
          </div>
          <div className="activity-list">
            {activities.map((activity) => (
              <div className="activity-item" key={activity}>
                <div className="activity-dot" />
                <p>{activity}</p>
              </div>
            ))}
          </div>
        </div>
      </section>
    </div>
  )
}

function UsersView({ users }) {
  return (
    <section className="panel">
      <div className="panel-head">
        <div>
          <p className="eyebrow">User Management</p>
          <h3>Users and token state</h3>
        </div>
      </div>

      <div className="table-wrap">
        <table className="data-table">
          <thead>
            <tr>
              <th>User</th>
              <th>Role</th>
              <th>Tokens</th>
              <th>Wallet</th>
              <th>Progress</th>
              <th>Status</th>
            </tr>
          </thead>
          <tbody>
            {users.map((user) => (
              <tr key={user.email}>
                <td>
                  <div className="user-cell">
                    <div className="avatar">{user.name?.[0] || 'U'}</div>
                    <div>
                      <strong>{user.name}</strong>
                      <span>{user.email}</span>
                    </div>
                  </div>
                </td>
                <td>{user.role}</td>
                <td className={user.tokens < 100 ? 'danger-text' : 'accent-text'}>
                  {user.tokens}
                </td>
                <td>{user.wallet}</td>
                <td>{user.progress}</td>
                <td>
                  <span className={`status-pill ${statusClass(user.status)}`}>
                    {user.status}
                  </span>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  )
}

function ModulesView({ modules, onCreateModule, onEditModule }) {
  return (
    <section className="panel">
      <div className="panel-head">
        <div>
          <p className="eyebrow">Learning Zone</p>
          <h3>Module management</h3>
        </div>
        <button className="ghost-btn small" onClick={onCreateModule}>Add Module</button>
      </div>

      <div className="module-grid">
        {modules.map((module) => (
          <article className="module-card" key={module._id}>
            <div className="module-top">
              <div>
                <span className="module-type">{module.type || 'Module'}</span>
                <h4>{module.title}</h4>
              </div>
              <button className="icon-btn" onClick={() => onEditModule(module)}>Edit</button>
            </div>
            <p className="module-mode">{module.lessonMode}</p>
            <p className="card-label">Slug: {module.slug}</p>
            <p className="module-mode">
              Order: {module.order ?? 0} | Status: {module.isActive ? 'Active' : 'Inactive'}
            </p>
            <div className="token-rules">
              {(module.tokenRules || []).map((rule) => (
                <span key={rule}>{rule}</span>
              ))}
            </div>
            <div className="submodule-list">
              {(module.subModules || []).map((sub) => (
                <div className="submodule-item" key={sub._id || sub.title}>
                  <span>{sub.title}</span>
                  <button className="link-btn">
                    {sub.isFree ? 'Free' : `${sub.tokenCost || 0} tokens`}
                  </button>
                </div>
              ))}
            </div>
            <button className="primary-btn full" onClick={() => onEditModule(module)}>
              Open Module
            </button>
          </article>
        ))}
      </div>
    </section>
  )
}

function SubmodulesView({ submoduleGroups }) {
  return (
    <section className="panel">
      <div className="panel-head">
        <div>
          <p className="eyebrow">Sub Module Builder</p>
          <h3>Content structure preview</h3>
        </div>
      </div>

      <div className="builder-grid">
        {submoduleGroups.map((group) => (
          <div className="builder-card" key={group.moduleId}>
            <p className="card-label">Module Tree</p>
            <h4>{group.module}</h4>
            <ul>
              {group.items.map((item) => (
                <li key={item._id || item.title}>
                  {item.title}{' '}
                  {item.isFree ? '(Free)' : item.tokenCost ? `(${item.tokenCost} tokens)` : ''}
                </li>
              ))}
            </ul>
          </div>
        ))}
      </div>
    </section>
  )
}

function ReportsView({ reports }) {
  return (
    <div className="view-stack">
      <section className="grid-two">
        <div className="panel">
          <div className="panel-head">
            <div>
              <p className="eyebrow">Usage Reports</p>
              <h3>What needs attention</h3>
            </div>
          </div>
          <div className="activity-list">
            {(reports.insights || []).map((insight) => (
              <div className="activity-item" key={insight}>
                <div className="activity-dot" />
                <p>{insight}</p>
              </div>
            ))}
          </div>
        </div>

        <div className="panel">
          <div className="panel-head">
            <div>
              <p className="eyebrow">Admin Insight</p>
              <h3>Focus modules</h3>
            </div>
          </div>
          <div className="builder-card">
            <p className="card-label">Recommendation</p>
            <h4>{reports.recommendation?.title || 'No recommendation yet'}</h4>
            <p>{reports.recommendation?.message || 'Backend report insights will appear here.'}</p>
          </div>
        </div>
      </section>
    </div>
  )
}

function SettingsView({ settings }) {
  return (
    <section className="panel">
      <div className="panel-head">
        <div>
          <p className="eyebrow">Settings</p>
          <h3>System preferences</h3>
        </div>
      </div>

      <div className="builder-grid">
        <div className="builder-card">
          <p className="card-label">Token Economy</p>
          <h4>Base pricing</h4>
          <ul>
            <li>1 INR = {settings?.tokenPerRupee ?? '-'} tokens</li>
            <li>Low-token warning threshold = {settings?.lowTokenThreshold ?? '-'}</li>
            <li>Minimum withdrawal = Rs {settings?.minWithdrawalAmount ?? '-'}</li>
          </ul>
        </div>
        <div className="builder-card">
          <p className="card-label">Payment Config</p>
          <h4>Gateway base URL</h4>
          <ul>
            <li>{settings?.payuBaseUrl || 'Not configured'}</li>
          </ul>
        </div>
        <div className="builder-card">
          <p className="card-label">Current Backend Design</p>
          <h4>Connected resources</h4>
          <ul>
            <li>LearningModule model</li>
            <li>SubModule model</li>
            <li>Report controller</li>
          </ul>
        </div>
      </div>
    </section>
  )
}

function titleForView(view) {
  if (view === 'overview') return 'Admin dashboard for users and learning content'
  if (view === 'users') return 'Manage player accounts, tokens, and wallet state'
  if (view === 'modules') return 'Control Learning Zone modules and pricing'
  if (view === 'submodules') return 'Organize sub-modules and lesson structure'
  if (view === 'reports') return 'Track activity, usage, and learning performance'
  return 'Configure admin rules and system preferences'
}

function primaryActionForView(view) {
  if (view === 'users') return 'Create User'
  if (view === 'submodules') return 'Create Sub Module'
  if (view === 'reports') return 'Generate Report'
  if (view === 'settings') return 'Save Settings'
  return 'Create Module'
}

function statusClass(status) {
  if (status === 'Active') return 'status-active'
  if (status === 'At Risk') return 'status-risk'
  return 'status-inactive'
}

export default App
