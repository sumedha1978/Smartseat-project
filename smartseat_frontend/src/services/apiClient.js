import axios from "axios";
import config from "./config";

/**
 * Shared Axios instance used by all service files.
 * - Base URL, JSON headers, and auth interceptor configured once.
 * - 401 responses auto-clear session and redirect to /login.
 */
const apiClient = axios.create({
  baseURL: config.serverURL,
  headers: {
    "Content-Type": "application/json",
    Accept: "application/json",
  },
});

// ── Request interceptor: attach Bearer token automatically ──
apiClient.interceptors.request.use((reqConfig) => {
  const token = sessionStorage.getItem("token");
  const isLoggedIn = sessionStorage.getItem("isLoggedIn") === "true";

  if (token && isLoggedIn) {
    reqConfig.headers.Authorization = `Bearer ${token}`;
  }
  return reqConfig;
});

// ── Response interceptor: global 401 handling ──
apiClient.interceptors.response.use(
  (response) => response,
  (error) => {
    if (error.response?.status === 401) {
      sessionStorage.clear();
      // Only redirect if not already on the login page or if the request was not a login request
      if (
        window.location.pathname !== "/login" &&
        !error.config?.url?.includes("auth/login")
      ) {
        window.location.href = "/login";
      }
    }
    return Promise.reject(error);
  }
);

export default apiClient;
