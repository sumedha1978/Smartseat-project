import { useEffect, useRef, useState, useCallback } from "react";
import config from "./config";

/**
 * Lightweight WebSocket manager with auto-reconnect.
 */

const MAX_RECONNECT_DELAY = 30000;
const INITIAL_RECONNECT_DELAY = 2000;

export function useWebSocket(topic, { enabled = true } = {}) {
  const [data, setData] = useState(null);
  const [isConnected, setIsConnected] = useState(false);
  const wsRef = useRef(null);
  const reconnectTimer = useRef(null);
  const reconnectDelay = useRef(INITIAL_RECONNECT_DELAY);
  const mountedRef = useRef(true);

  const connect = useCallback(() => {
    if (!enabled || !topic) return;

    if (
      wsRef.current &&
      (wsRef.current.readyState === WebSocket.OPEN ||
        wsRef.current.readyState === WebSocket.CONNECTING)
    ) {
      return;
    }

    const token = sessionStorage.getItem("token");
    const wsBase = (config.wsURL || config.serverURL.replace(/^http/, "ws")).replace(/\/$/, "");
    const topicPath = topic.startsWith("/") ? topic : `/${topic}`;
    const url = `${wsBase}${topicPath}${token ? `?token=${token}` : ""}`;

    try {
      const ws = new WebSocket(url);
      wsRef.current = ws;

      ws.onopen = () => {
        if (!mountedRef.current) return;
        setIsConnected(true);
        reconnectDelay.current = INITIAL_RECONNECT_DELAY;
      };

      ws.onmessage = (event) => {
        if (!mountedRef.current) return;
        try {
          setData(JSON.parse(event.data));
        } catch {
          setData(event.data);
        }
      };

      ws.onclose = (event) => {
        if (!mountedRef.current) return;
        setIsConnected(false);
        if (event.code !== 1000) scheduleReconnect();
      };

      ws.onerror = () => {
        if (!mountedRef.current) return;
        setIsConnected(false);
      };
    } catch {
      scheduleReconnect();
    }
  }, [topic, enabled]);

  const scheduleReconnect = useCallback(() => {
    if (!mountedRef.current) return;
    clearTimeout(reconnectTimer.current);
    reconnectTimer.current = setTimeout(() => {
      reconnectDelay.current = Math.min(
        reconnectDelay.current * 2,
        MAX_RECONNECT_DELAY
      );
      connect();
    }, reconnectDelay.current);
  }, [connect]);

  const send = useCallback((message) => {
    if (wsRef.current?.readyState === WebSocket.OPEN) {
      wsRef.current.send(
        typeof message === "string" ? message : JSON.stringify(message)
      );
    }
  }, []);

  useEffect(() => {
    mountedRef.current = true;
    connect();
    return () => {
      mountedRef.current = false;
      clearTimeout(reconnectTimer.current);
      if (wsRef.current) {
        wsRef.current.close(1000, "Component unmounted");
        wsRef.current = null;
      }
    };
  }, [connect]);

  return { data, isConnected, send };
}

/**
 * Hook that polls immediately AND tries WebSocket in parallel.
 * - Polling starts instantly so the UI gets data fast.
 * - If WS connects successfully, polling stops and WS data takes over.
 * - This ensures the fastest possible initial load.
 */
export function useRealtimeData({ wsTopic, fetchFn, pollInterval = 10000 }) {
  const { data: wsData, isConnected } = useWebSocket(wsTopic);
  const [polledData, setPolledData] = useState(null);
  const [source, setSource] = useState("loading");
  const intervalRef = useRef(null);
  const fetchFnRef = useRef(fetchFn);
  fetchFnRef.current = fetchFn;

  // Always do an immediate fetch on mount or when the topic changes (e.g. userId becomes available)
  useEffect(() => {
    let cancelled = false;
    const initialFetch = async () => {
      try {
        const result = await fetchFnRef.current();
        if (!cancelled) {
          setPolledData(result);
          setSource("poll");
        }
      } catch {
        // silent — WS may still deliver data
      }
    };
    initialFetch();
    return () => { cancelled = true; };
  }, [wsTopic]);

  // When WS connects and delivers data, switch to WS and stop polling
  useEffect(() => {
    if (isConnected && wsData !== null) {
      setSource("ws");
      clearInterval(intervalRef.current);
    }
  }, [isConnected, wsData]);

  // Continue polling only when WS is NOT connected
  useEffect(() => {
    if (isConnected) return;

    intervalRef.current = setInterval(async () => {
      try {
        const result = await fetchFnRef.current();
        setPolledData(result);
        setSource("poll");
      } catch {
        // silent
      }
    }, pollInterval);

    return () => clearInterval(intervalRef.current);
  }, [isConnected, pollInterval]);

  return {
    data: isConnected && wsData !== null ? wsData : polledData,
    isConnected,
    source,
  };
}
