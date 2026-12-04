import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogDescription } 
from "../../../components/ui/dialog";

export default function DetailedMetricDialog({ open, onClose, metric }) {
  return (
    <Dialog open={open} onOpenChange={onClose}>
      <DialogContent className="max-w-2xl">
        <DialogHeader>
          <DialogTitle>Detailed Metric View</DialogTitle>
          <DialogDescription>
            Historical trend and detailed analysis for <b>{metric}</b>
          </DialogDescription>
        </DialogHeader>

        <div className="py-6">
          <p className="text-muted-foreground text-sm text-center">
            Click outside to close.  
            A future enhancement will include real-time charts here.
          </p>
        </div>
      </DialogContent>
    </Dialog>
  );
}
