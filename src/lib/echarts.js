import * as echarts from 'echarts/core';
import { BarChart, BoxplotChart, ScatterChart, LineChart } from 'echarts/charts';
import {
  GridComponent,
  TooltipComponent,
  LegendComponent,
  DataZoomComponent,
  MarkAreaComponent,
  MarkLineComponent,
  TitleComponent
} from 'echarts/components';
import { CanvasRenderer } from 'echarts/renderers';

echarts.use([
  BarChart, BoxplotChart, ScatterChart, LineChart,
  GridComponent, TooltipComponent, LegendComponent, DataZoomComponent, MarkAreaComponent, MarkLineComponent, TitleComponent,
  CanvasRenderer
]);

const FONT = 'Mulish, system-ui, sans-serif';

export const AXIS = {
  axisLine: { lineStyle: { color: '#d5dbe1' } },
  axisTick: { show: false },
  axisLabel: { color: '#5b6573', fontFamily: FONT, fontSize: 12 },
  splitLine: { lineStyle: { color: '#eef1f4' } },
  nameTextStyle: { color: '#5b6573', fontFamily: FONT, fontSize: 12, fontWeight: 700 }
};

export const TOOLTIP = {
  backgroundColor: '#ffffff',
  borderColor: '#e3e7ec',
  borderWidth: 1,
  textStyle: { color: '#1d2733', fontFamily: FONT, fontSize: 13 },
  extraCssText: 'box-shadow: 0 4px 14px rgba(16,24,40,.12); border-radius: 8px;'
};

export const LEGEND = {
  textStyle: { color: '#5b6573', fontFamily: FONT, fontSize: 12 },
  itemWidth: 10,
  itemHeight: 10,
  icon: 'roundRect'
};

// ggplot2 theme_classic: black axis lines and ticks, no grid
export const CLASSIC = {
  axisLine: { show: true, onZero: false, lineStyle: { color: '#000000', width: 1 } },
  axisTick: { show: true, lineStyle: { color: '#333333' } },
  axisLabel: { color: '#4d4d4d', fontFamily: FONT, fontSize: 12 },
  splitLine: { show: false },
  nameTextStyle: { color: '#000000', fontFamily: FONT, fontSize: 13 }
};

// ggplot2 theme_light / theme_minimal: light grid, no axis line
export const LIGHT = {
  axisLine: { show: false },
  axisTick: { show: false },
  axisLabel: { color: '#4d4d4d', fontFamily: FONT, fontSize: 12 },
  splitLine: { show: true, lineStyle: { color: '#e5e5e5' } },
  nameTextStyle: { color: '#000000', fontFamily: FONT, fontSize: 13 }
};

export { echarts };
