import React, { useEffect, useState, useCallback, useMemo } from "react";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "../components/ui/card";
import { Badge } from "../components/ui/badge";
import { Button } from "../components/ui/button";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "../components/ui/select";
import {
  Popover,
  PopoverContent,
  PopoverTrigger,
} from "../components/ui/popover";
import { Tabs, TabsList, TabsTrigger } from "../components/ui/tabs";
import {
  Filter,
  Wind,
  Flame,
  Gauge,
  Activity,
  User,
  Loader2,
  ChevronLeft,
  ChevronRight,
  Download,
} from "lucide-react";
import {
  ResponsiveContainer,
  PieChart,
  Pie,
  Cell,
  BarChart,
  Bar,
  CartesianGrid,
  XAxis,
  YAxis,
  Tooltip,
} from "recharts";

import { useRealtimeData } from "../services/useWebSocket";
import SeatStatsService from "../services/seatstatsservice";
import Operatorservice from "../services/operatorservice";
import { exportDiagnosticReport } from "../services/diagnosticReport";

// ── Color palette ──
const COLORS = {
  suspension: ["#1eb6a6", "#169388"],
  lumbar: ["#4b7ff1", "#6e7075", "#a2b1c6"],
  fan: ["#1eb6a6", "#344054"],
  heater: ["#f7792e", "#f9964a", "#344054"],
};

// ── Shared tooltip for pie charts ──
const renderPieTooltip = ({ active, payload }) => {
  if (active && payload?.length) {
    return (
      <div className="rounded-md bg-card border border-border px-2 py-1 text-xs shadow-sm">
        <span className="font-medium">{payload[0].name}: </span>
        <span>{payload[0].value}%</span>
      </div>
    );
  }
  return null;
};

// ── Helper: calculate percentage ──
function pct(part, total) {
  return total === 0 ? 0 : Math.round((part / total) * 10000) / 100;
}

// ── Reusable Pie Card ──
function StatPieCard({ title, icon: Icon, iconColor, data, colors, legends }) {
  return (
    <Card className="border shadow-sm min-w-0">
      <CardHeader className="pb-2 md:pb-3">
        <CardTitle className="flex items-center gap-2 text-sm md:text-base">
          <Icon className={`h-4 w-4 ${iconColor}`} />
          {title}
        </CardTitle>
      </CardHeader>
      <CardContent className="px-3 md:px-6">
        <div className="flex justify-center mb-3 md:mb-4">
          <PieChart width={120} height={120}>
            <Pie
              data={data}
              cx="50%"
              cy="50%"
              innerRadius={38}
              outerRadius={55}
              paddingAngle={3}
              dataKey="value"
              startAngle={90}
              endAngle={450}
            >
              {colors.map((c, i) => (
                <Cell key={i} fill={c} />
              ))}
            </Pie>
            <Tooltip content={renderPieTooltip} />
          </PieChart>
        </div>
        <div className="space-y-1.5">
          {legends.map((leg, i) => (
            <div
              key={i}
              className="flex items-center justify-between text-xs"
            >
              <div className="flex items-center gap-1.5">
                <div
                  className="h-2 w-2 rounded-full"
                  style={{ backgroundColor: colors[i] }}
                />
                <span className="text-muted-foreground">{leg.label}</span>
              </div>
              <span className="text-foreground font-medium">{leg.value}</span>
            </div>
          ))}
        </div>
      </CardContent>
    </Card>
  );
}

export default function OperatorDashboardPage() {
  // ── UI state ──
  const [filterOpen, setFilterOpen] = useState(false);
  const [timeRange, setTimeRange] = useState("day");
  const [userId, setUserId] = useState(null);
  const [tempUserId, setTempUserId] = useState(null);
  const [allUsers, setAllUsers] = useState([]);
  const [dateOffset, setDateOffset] = useState(0);

  // Reset offset when timeRange or userId changes
  useEffect(() => {
    setDateOffset(0);
  }, [timeRange, userId]);

  // ── Data state ──
  const [dailyUsage, setDailyUsage] = useState([]);
  const [weeklyUsage, setWeeklyUsage] = useState([]);
  const [userDetails, setUserDetails] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [lifecycleData, setLifecycleData] = useState([]);

  // ── WebSocket with polling fallback for live stats ──
  const statsFetcher = useCallback(
    () => (userId ? SeatStatsService.getSeatStats(userId) : Promise.resolve(null)),
    [userId]
  );
  const { data: stats } = useRealtimeData({
    wsTopic: userId ? `/ws/seatstats/stats/${userId}` : null,
    fetchFn: statsFetcher,
    // pollInterval: 5000,
  });

  const lifecycleFetcher = useCallback(
    () => (userId ? SeatStatsService.getAllMaintenanceAlerts(userId) : Promise.resolve([])),
    [userId]
  );
  const { data: liveLifecycle } = useRealtimeData({
    wsTopic: userId ? `/ws/seatstats/maintenance/${userId}` : null,
    fetchFn: lifecycleFetcher,
    // pollInterval: 5000,
  });

  // Sync lifecycle data from realtime source
  useEffect(() => {
    if (liveLifecycle && Array.isArray(liveLifecycle)) {
      setLifecycleData(liveLifecycle);
    }
  }, [liveLifecycle]);

  // ── Load users on mount ──
  useEffect(() => {
    const loadUsers = async () => {
      try {
        const response = await Operatorservice.getAllUsers();
        const users = response.data;
        setAllUsers(users);
        if (users.length > 0 && !userId) {
          setUserId(users[0].id);
          setTempUserId(users[0].id);
        }
      } catch (err) {
        console.error("Error loading users:", err);
      }
    };
    loadUsers();
  }, []);

  // ── Fetch non-realtime data independently when userId changes ──
  const fetchAllData = useCallback(() => {
    if (!userId) return;
    setLoading(true);
    setError(null);

    // Fetch user details
    Operatorservice.getUserById(userId)
      .then(setUserDetails)
      .catch((err) => {
        console.error("Error fetching user details:", err);
        setError("Failed to load some dashboard data");
      });

    // Fetch daily usage
    SeatStatsService.getDailyOccupiedHours(userId, dateOffset)
      .then((dailyRes) => {
        setDailyUsage(
          dailyRes.map((item) => ({
            time: item.date,
            hours: item.total_hours_occupied,
          }))
        );
      })
      .catch((err) => {
        console.error("Error fetching daily usage:", err);
        setError("Failed to load some dashboard data");
      })
      .finally(() => setLoading(false));

    // Fetch weekly usage
    SeatStatsService.getWeeklyOccupiedHours(userId, dateOffset)
      .then((weeklyRes) => {
        setWeeklyUsage(
          weeklyRes.map((item) => ({
            time: item.week,
            hours: item.total_hours_occupied,
          }))
        );
      })
      .catch((err) => {
        console.error("Error fetching weekly usage:", err);
        setError("Failed to load some dashboard data");
      });
  }, [userId, dateOffset]);

  useEffect(() => {
    fetchAllData();
  }, [fetchAllData]);

  // ── Memoized pie data calculations ──
  const suspensionData = useMemo(() => {
    const compressorCount =
      (stats?.suspension?.compressorOn ?? 0) +
      (stats?.suspension?.compressorOff ?? 0);
    const valveCount =
      (stats?.suspension?.valveOn ?? 0) +
      (stats?.suspension?.valveOff ?? 0);
    const total = compressorCount + valveCount;
    return {
      compressorCount,
      valveCount,
      chart: [
        { name: "Compressor", value: total === 0 ? 50 : pct(compressorCount, total) },
        { name: "Valve", value: total === 0 ? 50 : pct(valveCount, total) },
      ],
    };
  }, [stats?.suspension]);

const lumbarData = useMemo(() => {
  const compressorCount =
    (stats?.lumbar?.compressorOn ?? 0) +
    (stats?.lumbar?.compressorOff ?? 0);

  const valve2 =
    (stats?.lumbar?.valve2On ?? 0) + (stats?.lumbar?.valve2Off ?? 0);

  const valve3 =
    (stats?.lumbar?.valve3On ?? 0) + (stats?.lumbar?.valve3Off ?? 0);

  const total = compressorCount + valve2 + valve3;

  return {
    compressorCount,
    valve2,
    valve3,
    // valvesTotal: valve2 + valve3,
    chart: [
      {
        name: "Compressor",
        value: total === 0 ? 33 : pct(compressorCount, total),
      },
      {
        name: "Valve 2",
        value: total === 0 ? 33 : pct(valve2, total),
      },
      {
        name: "Valve 3",
        value: total === 0 ? 34 : pct(valve3, total),
      },
    ],
  };
}, [stats?.lumbar]);
  const fanData = useMemo(() => {
    const onCount = stats?.fan?.on ?? 0;
    const offCount = stats?.fan?.off ?? 0;
    const total = onCount + offCount;
    return {
      onCount,
      offCount,
      chart: [
        { name: "On", value: total === 0 ? 0 : pct(onCount, total) },
        { name: "Off", value: total === 0 ? 100 : pct(offCount, total) },
      ],
    };
  }, [stats?.fan]);

  const heaterData = useMemo(() => {
    const highCount = stats?.heater?.highCount ?? 0;
    const lowCount = stats?.heater?.lowCount ?? 0;
    const offCount = stats?.heater?.offCount ?? 0;
    const total = highCount + lowCount + offCount;
    return {
      highCount,
      lowCount,
      offCount,
      total,
      chart:
        total === 0
          ? [
              { name: "High", value: 0 },
              { name: "Low", value: 0 },
              { name: "Off", value: 100 },
            ]
          : [
              { name: "High", value: pct(highCount, total) },
              { name: "Low", value: pct(lowCount, total) },
              { name: "Off", value: pct(offCount, total) },
            ],
    };
  }, [stats?.heater]);

  // ── Chart data selector ──
  const seatUsageData = useMemo(() => {
    if (timeRange === "day") {
      return dailyUsage.length > 0 ? dailyUsage : [{ time: "---", hours: 0 }];
    }
    if (timeRange === "week") {
      return weeklyUsage.length > 0
        ? weeklyUsage
        : [{ time: "---", hours: 0 }];
    }
    return [{ time: "---", hours: 0 }];
  }, [timeRange, dailyUsage, weeklyUsage]);

  // ── Export current operator diagnostics as a PDF download ──
  const [exporting, setExporting] = useState(false);
  const handleExportReport = useCallback(() => {
    setExporting(true);
    try {
      exportDiagnosticReport({ userDetails, stats, lifecycleData });
    } catch (err) {
      console.error("Failed to export diagnostic report:", err);
    } finally {
      setTimeout(() => setExporting(false), 800);
    }
  }, [userDetails, stats, lifecycleData]);

  if (error) {
    return (
      <div className="p-6">
        <div className="text-red-600">Error: {error}</div>
      </div>
    );
  }

  return (
    <div className="pt-0 pb-4 md:pb-6 px-4 md:px-6 max-w-full overflow-x-hidden space-y-6">
      {/* ── Header ── */}
      <div className="flex items-center justify-between flex-wrap gap-4">
        <div>
          <h1 className="text-2xl font-semibold text-foreground">
            Operator Dashboard
          </h1>
          <p className="text-sm text-muted-foreground mt-1">
            Monitor operator seat management and usage statistics
          </p>
        </div>

        <div className="flex items-center gap-2">
        {/* Export Report Button */}
        <Button
          variant="outline"
          className="gap-2"
          onClick={handleExportReport}
          disabled={exporting || !userDetails}
        >
          {exporting ? (
            <Loader2 className="h-4 w-4 animate-spin" />
          ) : (
            <Download className="h-4 w-4" />
          )}
          Export Report
        </Button>

        {/* User Filter Popover */}
        <Popover
          open={filterOpen}
          onOpenChange={(open) => {
            setFilterOpen(open);
            if (open) setTempUserId(userId);
          }}
        >
          <PopoverTrigger asChild>
            <Button variant="outline" className="gap-2">
              <Filter className="h-4 w-4" />
              Filters
            </Button>
          </PopoverTrigger>
          <PopoverContent className="w-80" align="end">
            <div className="space-y-4">
              <h3 className="mb-2 font-medium">Filter Options</h3>
              <div className="space-y-2">
                <label className="text-sm text-muted-foreground">
                  Select User
                </label>
                <Select
                  value={tempUserId ? tempUserId.toString() : undefined}
                  onValueChange={(val) => setTempUserId(Number(val))}
                >
                  <SelectTrigger>
                    <SelectValue placeholder="Select User" />
                  </SelectTrigger>
                  <SelectContent>
                    {allUsers.length > 0 ? (
                      allUsers.map((u) => (
                        <SelectItem key={u.id} value={u.id.toString()}>
                          {u.name} (ID: {u.id})
                        </SelectItem>
                      ))
                    ) : (
                      <SelectItem disabled value="none">No users found</SelectItem>
                    )}
                  </SelectContent>
                </Select>
              </div>
              <Button
                className="w-full bg-primary-600 hover:bg-primary-700"
                onClick={() => {
                  if (tempUserId) {
                    setUserId(tempUserId);
                  }
                  setFilterOpen(false);
                }}
              >
                Apply Filter
              </Button>
            </div>
          </PopoverContent>
        </Popover>
        </div>
      </div>

      {/* ── Operator Info Card ── */}
      <Card className="border shadow-sm">
        <CardHeader className="pb-3 pt-2">
          <div className="flex items-center gap-4">
            <div className="h-12 w-12 rounded-full bg-emerald-100 dark:bg-emerald-900/40 flex items-center justify-center">
              <User className="h-6 w-6 text-emerald-600 dark:text-emerald-400" />
            </div>
            <div className="space-y-0.5">
              <CardTitle className="text-base font-semibold leading-tight">
                {userDetails?.name ?? "Operator"}
              </CardTitle>
              <p className="text-xs text-muted-foreground">
                Username:{" "}
                <span className="text-foreground">
                  {userDetails?.username ?? "-"}
                </span>
              </p>
              <p className="text-xs text-muted-foreground">
                Age:{" "}
                <span className="text-foreground">
                  {userDetails?.age ?? "-"}
                </span>
              </p>
              <p className="text-xs text-muted-foreground">
                Gender:{" "}
                <span className="text-foreground capitalize">
                  {userDetails?.gender ?? "-"}
                </span>
              </p>
            </div>
          </div>
        </CardHeader>
      </Card>

      {/* ── Seat Statistics Pies ── */}
      <div className="w-full overflow-x-hidden">
        <h2 className="text-base md:text-lg font-semibold text-foreground mb-4">
          Seat Statistics
        </h2>

        {loading && !stats ? (
          /* Skeleton cards — feels instant instead of a blank spinner */
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3 md:gap-4 mb-6">
            {[1, 2, 3, 4].map((i) => (
              <Card key={i} className="border shadow-sm min-w-0 animate-pulse">
                <CardHeader className="pb-2">
                  <div className="h-4 w-24 bg-muted rounded" />
                </CardHeader>
                <CardContent className="px-3">
                  <div className="flex justify-center mb-3">
                    <div className="h-[120px] w-[120px] rounded-full bg-muted" />
                  </div>
                  <div className="space-y-2">
                    <div className="h-3 w-full bg-muted rounded" />
                    <div className="h-3 w-3/4 bg-muted rounded" />
                  </div>
                </CardContent>
              </Card>
            ))}
          </div>
        ) : (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3 md:gap-4 mb-6">
            <StatPieCard
              title="Suspension"
              icon={Gauge}
              iconColor="text-emerald-600"
              data={suspensionData.chart}
              colors={COLORS.suspension}
              legends={[
                { label: "Compressor", value: `${suspensionData.compressorCount} count` },
                { label: "Valve", value: `${suspensionData.valveCount} count` },
              ]}
            />
            <StatPieCard
              title="Lumbar"
              icon={Activity}
              iconColor="text-blue-500"
              data={lumbarData.chart}
              colors={COLORS.lumbar}
              legends={[
                { label: "Compressor", value: `${lumbarData.compressorCount} count` },
                { label: "Valve 2", value: `${lumbarData.valve2} count` },
                { label: "Valve 3", value: `${lumbarData.valve3} count` },
              ]}
            />
            <StatPieCard
              title="Fan"
              icon={Wind}
              iconColor="text-cyan-500"
              data={fanData.chart}
              colors={COLORS.fan}
              legends={[
                { label: "On", value: `${fanData.onCount} count` },
                { label: "Off", value: `${fanData.offCount} count` },
              ]}
            />

            {/* Heater — 3 slices so uses inline layout */}
            <Card className="border shadow-sm min-w-0">
              <CardHeader className="pb-2 md:pb-3">
                <CardTitle className="flex items-center gap-2 text-sm md:text-base">
                  <Flame className="h-4 w-4 text-orange-500" />
                  Heater
                </CardTitle>
              </CardHeader>
              <CardContent className="px-3 md:px-6">
                <div className="flex justify-center mb-3 md:mb-4">
                  <PieChart width={120} height={120}>
                    <Pie
                      data={heaterData.chart}
                      cx="50%"
                      cy="50%"
                      innerRadius={38}
                      outerRadius={55}
                      paddingAngle={3}
                      dataKey="value"
                      startAngle={90}
                      endAngle={450}
                    >
                      {COLORS.heater.map((c, i) => (
                        <Cell key={i} fill={c} />
                      ))}
                    </Pie>
                    <Tooltip content={renderPieTooltip} />
                  </PieChart>
                </div>
                <div className="space-y-1.5">
                  {["High", "Low", "Off"].map((label, i) => (
                    <div
                      key={label}
                      className="flex items-center justify-between text-xs"
                    >
                      <div className="flex items-center gap-1.5">
                        <div
                          className="h-2 w-2 rounded-full"
                          style={{ backgroundColor: COLORS.heater[i] }}
                        />
                        <span className="text-muted-foreground">{label}</span>
                      </div>
                      <span className="text-foreground font-medium">
                        {[heaterData.highCount, heaterData.lowCount, heaterData.offCount][i]} count
                      </span>
                    </div>
                  ))}
                  <div className="pt-2 mt-2 border-t border-border flex items-center justify-between text-xs">
                    <span className="text-muted-foreground">Total Events</span>
                    <span className="text-foreground font-semibold">
                      {heaterData.total} count
                    </span>
                  </div>
                </div>
              </CardContent>
            </Card>
          </div>
        )}
      </div>

      {/* ── Component Lifecycle Status ── */}
      {lifecycleData.length > 0 && (
        <div className="w-full">
          <h2 style={{ fontSize: "16px", fontWeight: 600, marginBottom: "12px" }}>
            Component Lifecycle Status
          </h2>

          <div
            style={{
              display: "grid",
              gridTemplateColumns: "repeat(3, 1fr)",
              gap: "16px"
            }}
          >
            {lifecycleData.map((item, index) => {
              // Derive used % from actual cycles ((limit - remaining) / limit)
              // so 1 used cycle isn't misread as 100%. Falls back to the
              // reported percent when counts are missing.
              const limit = Number(item.lifecycleLimit);
              const remaining = Number(item.remainingLifecycle);
              const percent =
                Number.isFinite(limit) && limit > 0 && Number.isFinite(remaining)
                  ? Math.min(100, Math.max(0, ((limit - remaining) / limit) * 100))
                  : Math.min(100, Number(item.lifecycleUsedPercent) || 0);

              // End-of-life: component fully consumed → maintenance required.
              const maintenance =
                item.maintenanceNeeded === true ||
                (Number.isFinite(limit) && limit > 0 &&
                  Number.isFinite(remaining) && remaining <= 0);

              const status =
                maintenance ? "MAINTENANCE NEEDED" :
                percent >= 90 ? "CRITICAL" :
                percent >= 70 ? "WARNING" :
                percent >= 40 ? "MODERATE" :
                "HEALTHY";

              const color =
                maintenance ? "#b91c1c" :
                status === "CRITICAL" ? "#ef4444" :
                status === "WARNING" ? "#f59e0b" :
                status === "MODERATE" ? "#3b82f6" :
                "#10b981";

              return (
                <Card key={index} className="border shadow-sm">
                  <CardContent style={{ padding: "12px" }}>

                    {/* HEADER */}
                    <div
                      style={{
                        display: "flex",
                        justifyContent: "space-between",
                        marginBottom: "6px"
                      }}
                    >
                      <span style={{ fontSize: "13px", fontWeight: 600 }}>
                        {item.name}
                      </span>

                      {/* STATUS (Outline only) */}
                      <span
                        style={{
                          fontSize: "10px",
                          fontWeight: 600,
                          padding: "2px 8px",
                          border: `1px solid ${color}`,
                          color: color,
                          borderRadius: "4px"
                        }}
                      >
                        {status}
                      </span>
                    </div>

                    {/* USAGE */}
                    <div
                      style={{
                        fontSize: "11px",
                        color: "#6b7280",
                        marginBottom: "6px"
                      }}
                    >
                      Usage: {item.usage}
                    </div>

                    {/* PROGRESS */}
                    <div style={{ marginBottom: "6px" }}>
                      <div
                        style={{
                          height: "4px",
                          background: "#e5e7eb",
                          borderRadius: "9999px",
                          overflow: "hidden"
                        }}
                      >
                        <div
                          style={{
                            width: `${percent}%`,
                            height: "100%",
                            background: color,
                            transition: "all 0.5s"
                          }}
                        />
                      </div>

                      <div
                        style={{
                          fontSize: "10px",
                          textAlign: "right",
                          color: "#6b7280",
                          marginTop: "2px"
                        }}
                      >
                        {percent.toFixed(1)}%
                      </div>
                    </div>

                    {/* FOOTER */}
                    <div
                      style={{
                        display: "flex",
                        justifyContent: "space-between",
                        fontSize: "11px"
                      }}
                    >
                      <div>
                        <div style={{ color: "#6b7280" }}>Rem</div>
                        <div>{item.remainingLifecycle}</div>
                      </div>

                      <div style={{ textAlign: "right" }}>
                        <div style={{ color: "#6b7280" }}>Limit</div>
                        <div>{item.lifecycleLimit}</div>
                      </div>
                    </div>

                  </CardContent>
                </Card>
              );
            })}
          </div>
        </div>
      )}

      {/* ── Seat Usage Bar Chart ── */}
      <Card>
        <CardHeader>
          <div className="flex items-center justify-between flex-wrap gap-4">
            <div>
              <CardTitle>Operator Seat Usage</CardTitle>
              <CardDescription>
                Operator Seat Occupied Overview
              </CardDescription>
            </div>
            <div className="flex items-center gap-4">
              <div className="flex items-center gap-2 bg-muted/50 p-1 rounded-md border">
                <Button 
                  variant="ghost" 
                  size="icon" 
                  className="h-8 w-8"
                  onClick={() => setDateOffset(o => o + 1)}
                >
                  <ChevronLeft className="h-4 w-4" />
                </Button>
                <div className="text-xs font-medium w-24 text-center text-muted-foreground ">
                  {dateOffset === 0 
                    ? "Current" 
                    : `${dateOffset} ${timeRange === "day" ? (dateOffset === 1 ? "week" : "weeks") : (dateOffset === 1 ? "month" : "months")} ago`}
                </div>
                <Button 
                  variant="ghost" 
                  size="icon" 
                  className="h-8 w-8"
                  onClick={() => setDateOffset(o => Math.max(0, o - 1))}
                  disabled={dateOffset === 0}
                >
                  <ChevronRight className="h-4 w-4" />
                </Button>
              </div>
              <Tabs
                value={timeRange}
                onValueChange={(value) => setTimeRange(value)}
              >
              <TabsList>
                <TabsTrigger value="day">Day</TabsTrigger>
                <TabsTrigger value="week">Week</TabsTrigger>
              </TabsList>
            </Tabs>
            </div>
          </div>
        </CardHeader>
        <CardContent>
          <ResponsiveContainer width="100%" height={280}>
            <BarChart data={seatUsageData}>
              <CartesianGrid
                strokeDasharray="3 3"
                className="stroke-muted"
                vertical={false}
              />
              <XAxis
                dataKey="time"
                className="text-xs"
                stroke="currentColor"
                opacity={0.7}
              />
              <YAxis
                className="text-xs"
                stroke="currentColor"
                opacity={0.7}
                label={{
                  value: "Hours",
                  angle: -90,
                  position: "insideLeft",
                  style: { fontSize: 12, fontWeight: 500 },
                }}
              />
              <Tooltip
                contentStyle={{
                  backgroundColor: "var(--color-card)",
                  border: "1px solid var(--color-border)",
                  borderRadius: "8px",
                  color: "var(--color-foreground)",
                }}
                labelStyle={{ color: "var(--color-foreground)" }}
                itemStyle={{ color: "var(--color-foreground)" }}
              />
              <Bar
                dataKey="hours"
                fill="#49afafff"
                radius={[6, 6, 0, 0]}
              />
            </BarChart>
          </ResponsiveContainer>
        </CardContent>
      </Card>
    </div>
  );
}
