import { useState, useEffect, useCallback } from "react";
import {
  Card,
  CardHeader,
  CardTitle,
  CardDescription,
  CardContent,
} from "../components/ui/card";
import { Button } from "../components/ui/button";
import { Badge } from "../components/ui/badge";
import {
  Plus,
  RefreshCcw,
  Loader2,
  User,
  Pencil,
  Trash2,
} from "lucide-react";
import { toast } from "sonner";
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
  DialogFooter,
  DialogDescription,
} from "../components/ui/dialog";
import { Input } from "../components/ui/input";
import { Label } from "../components/ui/label";
import {
  Select,
  SelectTrigger,
  SelectItem,
  SelectValue,
  SelectContent,
} from "../components/ui/select";

import { useRealtimeData } from "../services/useWebSocket";
import SeatService from "../services/seatservice";
import SeatDataService from "../services/seatdata";
import OperatorService from "../services/operatorservice";

export default function SeatManagementPage() {
  const [seats, setSeats] = useState([]);
  const [loading, setLoading] = useState(true);
  const [users, setUsers] = useState([]);
  const [isDialogOpen, setIsDialogOpen] = useState(false);
  const [saving, setSaving] = useState(false);
  const [editingSeat, setEditingSeat] = useState(null);
  const [isDeleteDialogOpen, setIsDeleteDialogOpen] = useState(false);
  const [selectedSeatId, setSelectedSeatId] = useState(null);
  const [formData, setFormData] = useState({ userId: "", seatvariant: "" });

  // ── WebSocket with polling fallback for live telemetry ──
  const telemetryFetcher = useCallback(() => SeatDataService.getAll(), []);
  const { data: seatStatus } = useRealtimeData({
    wsTopic: "/ws/seatdata/all-latest",
    fetchFn: telemetryFetcher,
    // pollInterval: 1000,
  });

  // Load seats and users on mount
  useEffect(() => {
    loadSeats();
    loadUsers();
  }, []);

  const loadSeats = async () => {
    try {
      setLoading(true);
      const data = await SeatService.getAllSeats();
      setSeats(data || []);
    } catch {
      toast.error("Error loading seat list");
    } finally {
      setLoading(false);
    }
  };

  const loadUsers = async () => {
    try {
      const res = await OperatorService.getAllUsers();
      if (res?.data) setUsers(res.data);
    } catch {
      toast.error("Failed to load users");
    }
  };

  const statusBadge = (value) =>
    value ? (
      <Badge className="bg-green-600 text-white">ON</Badge>
    ) : (
      <Badge className="bg-red-600 text-white">OFF</Badge>
    );

  const getUsernameById = (id) => {
    const user = users.find((u) => (u.operatorId || u.id) === Number(id));
    return user ? user.username || user.name : "Unknown";
  };

  const handleOpenDialog = (seat = null) => {
    setEditingSeat(seat);
    setFormData(
      seat
        ? { userId: seat.userId || "", seatvariant: seat.seatvariant || "" }
        : { userId: "", seatvariant: "" }
    );
    setIsDialogOpen(true);
  };

  const handleSave = async () => {
    setSaving(true);
    try {
      if (!editingSeat) {
        const newSeat = await SeatService.addSeat(formData);
        setSeats((prev) => [...prev, newSeat]);
        toast.success("Seat added!");
      } else {
        setSeats((prev) =>
          prev.map((item) =>
            item.id === editingSeat.id ? { ...item, ...formData } : item
          )
        );
        toast.success("Seat updated!");
      }
      setIsDialogOpen(false);
    } catch {
      toast.error("Failed to save");
    } finally {
      setSaving(false);
    }
  };

  // Use the WS/polled data, fallback to empty array
  const liveStatus = Array.isArray(seatStatus) ? seatStatus : [];

  return (
    <div className="space-y-6">
      {/* HEADER */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-foreground mb-1">Seat Management</h1>
          <p className="text-muted-foreground">
            Monitor seat status &amp; configurations
          </p>
        </div>
      </div>

      {/* SEAT LIST */}
      <Card>
        <CardHeader className="flex justify-between items-center">
          <div>
            <CardTitle>Seat List</CardTitle>
            <CardDescription>Seat-to-Operator mapping</CardDescription>
          </div>
          <Button
            className="flex gap-2 bg-primary-600 hover:bg-primary-700"
            onClick={() => handleOpenDialog()}
          >
            <Plus className="h-4 w-4" /> Add Seat
          </Button>
        </CardHeader>

        <CardContent>
          {loading ? (
            <div className="py-10 text-center">
              <Loader2 className="h-6 w-6 animate-spin mx-auto" />
            </div>
          ) : seats.length === 0 ? (
            <div className="py-10 text-center text-muted-foreground">
              No seats configured yet. Click "Add Seat" to get started.
            </div>
          ) : (
            <div className="border rounded-lg overflow-hidden">
              <table className="w-full text-sm table-fixed">
                <thead>
                  <tr className="border-b">
                    <th className="p-2 text-left w-24">Seat ID</th>
                    <th className="p-2 text-left w-32">User</th>
                    <th className="p-2 text-left w-32">Seat Variant</th>
                    <th className="p-2 text-left w-36">Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {seats.map((seat) => (
                    <tr
                      key={seat.id}
                      className="border-b hover:bg-muted/50 transition-colors"
                    >
                      <td className="p-3">{seat.id}</td>
                      <td className="p-3 flex items-center gap-2">
                        <User className="h-4 w-4 text-primary-600" />
                        {getUsernameById(seat.userId)}
                      </td>
                      <td className="p-3">{seat.seatvariant}</td>
                      <td className="p-3 flex gap-2">
                        <Button
                          size="sm"
                          variant="outline"
                          onClick={() => handleOpenDialog(seat)}
                        >
                          <Pencil className="w-4 h-4" />
                        </Button>
                        <Button
                          size="sm"
                          variant="destructive"
                          onClick={() => {
                            setSelectedSeatId(seat.id);
                            setIsDeleteDialogOpen(true);
                          }}
                        >
                          <Trash2 className="w-4 h-4" />
                        </Button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </CardContent>
      </Card>

      {/* LIVE SEAT TELEMETRY */}
      <Card>
        <CardHeader className="flex justify-between items-center">
          <div>
            <CardTitle>Live Seat Telemetry</CardTitle>
            <CardDescription>Real-time data via WebSocket</CardDescription>
          </div>
          <Button
            size="sm"
            variant="outline"
            onClick={() => telemetryFetcher().then(() => toast.success("Refreshed"))}
          >
            <RefreshCcw className="h-4 w-4 mr-2" /> Refresh
          </Button>
        </CardHeader>

        <CardContent>
          {liveStatus.length === 0 ? (
            <div className="py-8 text-center text-muted-foreground">
              <Loader2 className="h-5 w-5 animate-spin mx-auto mb-2" />
              Waiting for telemetry data...
            </div>
          ) : (
            <div className="border rounded-lg overflow-auto max-h-96">
              <table className="w-full text-sm table-fixed">
                <thead>
                  <tr className="border-b">
                    <th className="p-2">User</th>
                    <th className="p-2">Susp Compressor</th>
                    <th className="p-2">Susp Valve</th>
                    <th className="p-2">Lumbar Comp</th>
                    <th className="p-2">Lumbar Valve 2</th>
                    <th className="p-2">Lumbar Valve 3</th>
                    <th className="p-2">Heater 1</th>
                    <th className="p-2">Heater 2</th>
                    <th className="p-2">Fan</th>
                    <th className="p-2 w-32">Timestamp</th>
                  </tr>
                </thead>
                <tbody>
                  {liveStatus.map((st) => (
                    <tr
                      key={st.id}
                      className="border-b hover:bg-muted/50 transition-colors"
                    >
                      <td className="p-2">{getUsernameById(st.userId)}</td>
                      <td className="p-2">
                        {statusBadge(st.suspensionCompressor1 === "1")}
                      </td>
                      <td className="p-2">
                        {statusBadge(st.suspensionValve1 === "1")}
                      </td>
                      <td className="p-2">
                        {statusBadge(st.lumbarCompressor2 === "1")}
                      </td>
                      <td className="p-2">
                        {statusBadge(st.lumbarValve2 === "1")}
                      </td>
                      <td className="p-2">
                        {statusBadge(st.lumbarValve3 === "1")}
                      </td>
                      <td className="p-2">
                        {statusBadge(st.heater1 === "1")}
                      </td>
                      <td className="p-2">
                        {statusBadge(st.heater2 === "1")}
                      </td>
                      <td className="p-2">{statusBadge(st.fan === "1")}</td>
                      <td className="p-2">
                        {st.timestamp
                          ? new Date(st.timestamp).toLocaleString()
                          : "-"}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </CardContent>
      </Card>

      {/* ADD / EDIT MODAL */}
      <Dialog open={isDialogOpen} onOpenChange={() => setIsDialogOpen(false)}>
        <DialogContent className="max-w-2xl">
          <DialogHeader>
            <DialogTitle className="flex items-center gap-2">
              <User className="h-5 w-5 text-primary-600" />
              {editingSeat ? "Edit Seat" : "Add New Seat"}
            </DialogTitle>
          </DialogHeader>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4 mt-4">
            <div>
              <Label>User</Label>
              <Select
                value={formData.userId}
                onValueChange={(v) =>
                  setFormData((p) => ({ ...p, userId: v }))
                }
              >
                <SelectTrigger>
                  <SelectValue placeholder="Select a user" />
                </SelectTrigger>
                <SelectContent>
                  {users.map((user) => (
                    <SelectItem
                      key={user.operatorId || user.id}
                      value={String(user.operatorId || user.id)}
                    >
                      {user.username || user.name}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
            <div>
              <Label>Seat Variant</Label>
              <Input
                value={formData.seatvariant}
                onChange={(e) =>
                  setFormData((p) => ({ ...p, seatvariant: e.target.value }))
                }
              />
            </div>
          </div>
          <DialogFooter className="mt-6">
            <Button
              variant="outline"
              onClick={() => setIsDialogOpen(false)}
            >
              Cancel
            </Button>
            <Button
              onClick={handleSave}
              disabled={saving}
              className="bg-primary-600 hover:bg-primary-700"
            >
              {saving ? (
                <>
                  <Loader2 className="h-4 w-4 mr-2 animate-spin" />
                  Saving...
                </>
              ) : editingSeat ? (
                "Update Seat"
              ) : (
                "Add Seat"
              )}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      {/* DELETE CONFIRMATION */}
      <Dialog open={isDeleteDialogOpen} onOpenChange={setIsDeleteDialogOpen}>
        <DialogContent className="max-w-sm p-4">
          <DialogHeader className="pb-2">
            <DialogTitle className="text-md">Confirm Delete</DialogTitle>
            <DialogDescription className="text-sm text-muted-foreground">
              Are you sure you want to delete this seat?
            </DialogDescription>
          </DialogHeader>
          <DialogFooter className="mt-3 flex justify-end gap-2">
            <Button
              variant="outline"
              size="sm"
              onClick={() => setIsDeleteDialogOpen(false)}
            >
              Cancel
            </Button>
            <Button
              size="sm"
              variant="destructive"
              onClick={async () => {
                try {
                  await SeatService.deleteSeat(selectedSeatId);
                  setSeats((prev) =>
                    prev.filter((s) => s.id !== selectedSeatId)
                  );
                  toast.success("Seat deleted");
                } catch {
                  toast.error("Delete failed");
                } finally {
                  setIsDeleteDialogOpen(false);
                }
              }}
            >
              Delete
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </div>
  );
}
