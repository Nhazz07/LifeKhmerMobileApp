package com.lifekhmer.dashboard.service;

import com.lifekhmer.dashboard.dto.response.DashboardOverviewResponse;
import com.lifekhmer.dashboard.dto.response.DashboardSummaryResponse;

public interface DashboardService {

    DashboardOverviewResponse getOverview();

    DashboardSummaryResponse getSummary();
}
